# ⑧ RDS（PostgreSQL）
# アプリのデータベース。AWS が管理する PostgreSQL のサーバーで、非公開サブネットに置く。
# 接続できるのは EC2 からだけ（RDS 用のセキュリティグループで、EC2 のセキュリティグループからの 5432 だけを通す）。
# 費用：作っている間ずっとかかる（db.t4g.micro とディスク）。使い終わったら destroy する。

# --- 管理者パスワード ---
# Terraform でランダムに作り、SSM パラメータストアに暗号化して置く（無料の標準パラメータ）。
# パスワードは手元の terraform.tfstate にも入る（.gitignore に入っているので GitHub には上がらない）。
resource "random_password" "db" {
  length  = 32
  special = false # RDS で使えない記号（/ @ " など）を避けるため、英数字だけにする
}

resource "aws_ssm_parameter" "db_password" {
  name        = "/${var.project_name}/db/password"
  description = "RDS の管理者パスワード"
  type        = "SecureString"
  value       = random_password.db.result
}

# --- RDS 用のセキュリティグループ ---
resource "aws_security_group" "db" {
  name        = "${var.project_name}-db-sg"
  description = "Allow PostgreSQL from the EC2 security group only"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-db-sg"
  }
}

# 入ってくる通信：EC2 のセキュリティグループが付いたものからの 5432 だけ（IP アドレスでは許可しない）
resource "aws_vpc_security_group_ingress_rule" "postgres_from_ec2" {
  security_group_id            = aws_security_group.db.id
  description                  = "PostgreSQL from EC2"
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
  referenced_security_group_id = aws_security_group.web.id
}

# 出ていく通信のルールは作らない（RDS から外へ出ていく必要はない）

# --- RDS を置くサブネットの組（非公開サブネット2つ） ---
resource "aws_db_subnet_group" "main" {
  name       = "${var.project_name}-db-subnet-group"
  subnet_ids = [for s in aws_subnet.private : s.id]

  tags = {
    Name = "${var.project_name}-db-subnet-group"
  }
}

# --- RDS 本体 ---
resource "aws_db_instance" "main" {
  identifier     = "${var.project_name}-db"
  engine         = "postgres"
  engine_version = var.db_engine_version
  instance_class = var.db_instance_class

  # ディスク：gp3・暗号化あり
  allocated_storage = var.db_allocated_storage
  storage_type      = "gp3"
  storage_encrypted = true

  db_name  = var.db_name
  username = var.db_username
  password = random_password.db.result

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.db.id]
  publicly_accessible    = false # インターネットからは接続できない
  multi_az               = false # 1台だけ（費用を抑える）

  # apply → 確認 → destroy の使い方に合わせた設定
  backup_retention_period = 0     # 自動バックアップを取らない（destroy でデータは消える前提）
  skip_final_snapshot     = true  # 消すときに最後のバックアップを取らない
  deletion_protection     = false # Terraform で消せるようにする
  apply_immediately       = true  # 設定の変更をすぐに反映する

  tags = {
    Name = "${var.project_name}-db"
  }
}
