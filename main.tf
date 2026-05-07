# =========================
# SSH KEY
# =========================

resource "tls_private_key" "hybytes_lab_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "local_file" "hybytes_lab_pem" {
  content         = tls_private_key.hybytes_lab_key.private_key_pem
  filename        = "hybytes-lab-key.pem"
  file_permission = "0400"
}

resource "aws_key_pair" "hybytes_lab_keypair" {
  key_name   = "hybytes-lab-key"
  public_key = tls_private_key.hybytes_lab_key.public_key_openssh
}

# =========================
# VPC
# =========================

resource "aws_vpc" "hybytes_lab_vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true

  tags = {
    Name = "hybytes-lab-vpc"
  }
}

# =========================
# IGW
# =========================

resource "aws_internet_gateway" "hybytes_lab_igw" {
  vpc_id = aws_vpc.hybytes_lab_vpc.id

  tags = {
    Name = "hybytes-lab-igw"
  }
}

# =========================
# PUBLIC SUBNET
# =========================

resource "aws_subnet" "hybytes_lab_public_subnet" {
  vpc_id                  = aws_vpc.hybytes_lab_vpc.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true

  tags = {
    Name = "hybytes-lab-public-subnet"
  }
}

# =========================
# PRIVATE SUBNET
# =========================

resource "aws_subnet" "hybytes_lab_private_subnet" {
  vpc_id     = aws_vpc.hybytes_lab_vpc.id
  cidr_block = "10.0.2.0/24"

  tags = {
    Name = "hybytes-lab-private-subnet"
  }
}

# =========================
# EIP
# =========================

resource "aws_eip" "hybytes_lab_eip" {
  domain = "vpc"
}

# =========================
# NAT GATEWAY
# =========================

resource "aws_nat_gateway" "hybytes_lab_nat_gateway" {
  allocation_id = aws_eip.hybytes_lab_eip.id
  subnet_id     = aws_subnet.hybytes_lab_public_subnet.id

  depends_on = [
    aws_internet_gateway.hybytes_lab_igw
  ]

  tags = {
    Name = "hybytes-lab-nat-gateway"
  }
}

# =========================
# PUBLIC RT
# =========================

resource "aws_route_table" "hybytes_lab_public_rt" {
  vpc_id = aws_vpc.hybytes_lab_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.hybytes_lab_igw.id
  }

  tags = {
    Name = "hybytes-lab-public-rt"
  }
}

# =========================
# PRIVATE RT
# =========================

resource "aws_route_table" "hybytes_lab_private_rt" {
  vpc_id = aws_vpc.hybytes_lab_vpc.id

  # INTENTIONALLY BROKEN
  # NAT ROUTE MISSING

  tags = {
    Name = "hybytes-lab-private-rt"
  }
}

# =========================
# ROUTE TABLE ASSOCIATIONS
# =========================

resource "aws_route_table_association" "public_assoc" {
  subnet_id      = aws_subnet.hybytes_lab_public_subnet.id
  route_table_id = aws_route_table.hybytes_lab_public_rt.id
}

resource "aws_route_table_association" "private_assoc" {

  # INTENTIONALLY WRONG

  subnet_id      = aws_subnet.hybytes_lab_private_subnet.id
  route_table_id = aws_route_table.hybytes_lab_public_rt.id
}

# =========================
# NACL
# =========================

resource "aws_network_acl" "hybytes_lab_private_nacl" {
  vpc_id = aws_vpc.hybytes_lab_vpc.id

  subnet_ids = [
    aws_subnet.hybytes_lab_private_subnet.id
  ]

  # ALLOW INBOUND ALL

  ingress {
    rule_no    = 100
    protocol   = "-1"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 0
    to_port    = 0
  }

  # INTENTIONALLY BROKEN
  # BLOCK EPHEMERAL OUTBOUND

  egress {
    rule_no    = 100
    protocol   = "tcp"
    action     = "deny"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  # ALLOW 80

  egress {
    rule_no    = 110
    protocol   = "tcp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 80
    to_port    = 80
  }

  # ALLOW 443

  egress {
    rule_no    = 120
    protocol   = "tcp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 443
    to_port    = 443
  }

  tags = {
    Name = "hybytes-lab-private-nacl"
  }
}

# =========================
# SECURITY GROUPS
# =========================

resource "aws_security_group" "hybytes_lab_bastion_sg" {
  name   = "hybytes-lab-bastion-sg"
  vpc_id = aws_vpc.hybytes_lab_vpc.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "hybytes_lab_ec2_sg" {
  name   = "hybytes-lab-ec2-sg"
  vpc_id = aws_vpc.hybytes_lab_vpc.id

  ingress {
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.hybytes_lab_bastion_sg.id]
  }

  # WRONG PORT

  ingress {
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# =========================
# AMI
# =========================

data "aws_ami" "ubuntu" {
  most_recent = true

  owners = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}

# =========================
# BASTION
# =========================

resource "aws_instance" "hybytes_lab_bastion" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t2.micro"
  subnet_id                   = aws_subnet.hybytes_lab_public_subnet.id
  associate_public_ip_address = true

  key_name = aws_key_pair.hybytes_lab_keypair.key_name

  vpc_security_group_ids = [
    aws_security_group.hybytes_lab_bastion_sg.id
  ]

  tags = {
    Name = "hybytes-lab-bastion"
  }
}

# =========================
# PRIVATE EC2
# =========================

resource "aws_instance" "hybytes_lab_ec2" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t2.micro"
  subnet_id                   = aws_subnet.hybytes_lab_private_subnet.id
  associate_public_ip_address = false

  key_name = aws_key_pair.hybytes_lab_keypair.key_name

  vpc_security_group_ids = [
    aws_security_group.hybytes_lab_ec2_sg.id
  ]

  user_data = file("userdata.sh")

  tags = {
    Name = "hybytes-lab-ec2"
  }
}
