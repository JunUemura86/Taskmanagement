# ⑦ EC2 の IP とアプリの URL
# terraform apply が終わると表示される。あとから terraform output でも見られる。
# 注意：EC2 を作り直すと IP は変わる。

output "public_ip" {
  description = "EC2 のパブリック IP アドレス"
  value       = aws_instance.app.public_ip
}

output "app_url" {
  description = "アプリの URL（自宅の IP からだけ開ける）"
  value       = "http://${aws_instance.app.public_ip}"
}

output "instance_id" {
  description = "EC2 のインスタンス ID"
  value       = aws_instance.app.id
}

output "db_endpoint" {
  description = "RDS の接続先（EC2 の中からだけ届く）"
  value       = aws_db_instance.main.address
}

output "db_port" {
  description = "RDS のポート"
  value       = aws_db_instance.main.port
}

output "db_name" {
  description = "RDS のデータベース名"
  value       = aws_db_instance.main.db_name
}

output "db_username" {
  description = "RDS の管理者ユーザー名"
  value       = aws_db_instance.main.username
}

output "db_password_parameter" {
  description = "DB パスワードを置いた SSM パラメータの名前（値そのものは表示しない）"
  value       = aws_ssm_parameter.db_password.name
}

output "ssh_command" {
  description = "SSH で EC2 に入るコマンド（Amazon Linux のユーザー名は ec2-user）"
  value       = "ssh -i ${var.ssh_private_key_path} ec2-user@${aws_instance.app.public_ip}"
}
