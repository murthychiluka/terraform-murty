
variable "instance_type" {
  description = "The type of instance to create"
  default     = ["t3.micro", "t3.small", "t3.medium"]
}

variable "instance_name" {
  description = "The name of the instance"
  default     = ["dev-server", "test-server", "prod-server"]
}

variable "ami_id" {
  description = "The AMI ID to use for the instance"
  default     = "ami-03bb220679d2049ac"
}




provider "aws" {
  region = "us-east-1"
}

resource "aws_instance" "example" {
  ami           = var.ami_id
  count         = length(var.instance_type)
  instance_type = var.instance_type[count.index]

  tags = {
    Name = var.instance_name[count.index]
  }
}
