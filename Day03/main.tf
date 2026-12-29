resource "aws_vpc" "murthyvpc" {
  cidr_block = var.vpc_cidr
}
resource "aws_subnet" "main" {
  vpc_id            = aws_vpc.murthyvpc.id
  cidr_block        = var.subnet_cidr
}
resource "aws_security_group" "main" {
  name        = "main_sg"
  description = "Main security group"
  vpc_id      = aws_vpc.murthyvpc.id

    ingress {
        from_port   = 80
        to_port     = 80
        protocol    = "tcp"
        cidr_blocks = [var.subnet_cidr]
    }

    egress {
        from_port   = 0
        to_port     = 0
        protocol    = "-1"
        cidr_blocks = [var.egress_cidr]
    }
}
resource "aws_instance" "main" {
  ami           = var.ami_id
  instance_type = var.instance_type
  subnet_id     = aws_subnet.main.id
  vpc_security_group_ids = [aws_security_group.main.id]

  tags = {
    Name = "${var.tags["Project"]}-${var.tags["Environment"]}"
  }
}
