# ⑥ EC2（t4g.micro・Amazon Linux 2023）
#
# Java について：EC2 には Java を直接入れない。
# EC2 に入れるのは Docker と Git だけで、Java（Spring Boot）と nginx は
# Docker のコンテナの中で動かす。Java はバックエンドのコンテナイメージに含まれる。
# データベース（PostgreSQL）は EC2 の中ではなく、RDS（rds.tf）を使う。

# Amazon Linux 2023（arm64 版）の最新の AMI を、AWS が公開しているパラメータから取る
data "aws_ssm_parameter" "al2023_arm64" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-arm64"
}

# --- SSH キー ---
# 鍵のペアは Mac で ssh-keygen を使って作る（秘密鍵は Mac の ~/.ssh にだけ置く）。
# AWS に渡すのは公開鍵（.pub）だけ。Terraform で鍵を作ると秘密鍵が state に残るので、そうしない。
resource "aws_key_pair" "app" {
  key_name   = "${var.project_name}-key"
  public_key = file(pathexpand(var.ssh_public_key_path))
}

# --- EC2 に付ける IAM ロール ---
# EC2 の中のプログラムが、SSM パラメータストアの DB パスワードを読めるようにする。
# 許可するのは、このアプリのパスワード1つを読むことだけ。

data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

data "aws_iam_policy_document" "read_db_password" {
  statement {
    actions   = ["ssm:GetParameter"]
    resources = [aws_ssm_parameter.db_password.arn]
  }
}

resource "aws_iam_role" "ec2" {
  name               = "${var.project_name}-ec2-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

resource "aws_iam_role_policy" "read_db_password" {
  name   = "read-db-password"
  role   = aws_iam_role.ec2.id
  policy = data.aws_iam_policy_document.read_db_password.json
}

resource "aws_iam_instance_profile" "ec2" {
  name = "${var.project_name}-ec2-profile"
  role = aws_iam_role.ec2.name
}

# --- EC2 本体 ---

resource "aws_instance" "app" {
  ami                    = data.aws_ssm_parameter.al2023_arm64.value
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public["a"].id
  vpc_security_group_ids = [aws_security_group.web.id]
  key_name               = aws_key_pair.app.key_name
  iam_instance_profile   = aws_iam_instance_profile.ec2.name

  # ディスク：20GB・gp3・暗号化あり
  root_block_device {
    volume_size           = var.root_volume_size
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  # インスタンスの情報を読む仕組み（IMDS）は、安全な v2 だけを使う
  metadata_options {
    http_tokens   = "required"
    http_endpoint = "enabled"
  }

  # 起動したときに1回だけ実行するスクリプト（スワップ・Docker・Git・clone・.env の作成・起動）
  # RDS の場所を渡すので、EC2 は RDS ができあがってから作られる（RDS の作成に 5〜10 分かかる）
  # パスワードそのものは渡さない（user_data は AWS の画面などから読めてしまうため）。
  # 渡すのは SSM パラメータの名前だけで、EC2 が起動したときに IAM ロールの権限で読み取る
  user_data = templatefile("${path.module}/user_data.sh.tftpl", {
    repo_url              = var.repo_url
    repo_branch           = var.repo_branch
    compose_file          = var.compose_file
    region                = var.region
    db_host               = aws_db_instance.main.address
    db_port               = aws_db_instance.main.port
    db_name               = aws_db_instance.main.db_name
    db_username           = aws_db_instance.main.username
    db_password_parameter = aws_ssm_parameter.db_password.name
  })

  # スクリプトを書き換えたら、EC2 を作り直して新しいスクリプトで起動する
  user_data_replace_on_change = true

  # AMI が新しくなっても、勝手に作り直さない（作り直すのは自分で決める）
  lifecycle {
    ignore_changes = [ami]
  }

  tags = {
    Name = "${var.project_name}-app"
  }
}
