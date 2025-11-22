resource "aws_instance" "my-ec2-1" {
  ami = var.ami
  instance_type = var.instance_type
  security_groups = [aws_security_group.my_sg.name]

  key_name = var.key_name

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "my-ec2-1"
  }
}

resource "aws_instance" "my-ec2-2" {
  ami = var.ami
  instance_type = var.instance_type
  security_groups = [aws_security_group.my_sg.name]

  key_name = var.key_name

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "my-ec2-2"
  }
}

resource "aws_security_group" "my_sg" {
  name = "web-sg"
  description = "Security group for web server"

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_public_ip]
    description = "Allow SSH from my IP"
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow HTTP from anywhere"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic"
  }
}
