output "bastion_public_ip" {
  value = aws_instance.hybytes_lab_bastion.public_ip
}

output "private_ec2_ip" {
  value = aws_instance.hybytes_lab_ec2.private_ip
}

output "bastion_ssh" {
  value = "ssh -i hybytes-lab-key.pem ubuntu@${aws_instance.hybytes_lab_bastion.public_ip}"
}
