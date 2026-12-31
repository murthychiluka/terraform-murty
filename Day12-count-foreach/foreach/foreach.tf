resource "aws_instance" "myinstance" {
    for_each = toset(["dev-server", "test-server", "prod-server"])
    ami = var.ami_id
    instance_type = var.instance_type[each.key]

    tags = {
        Name = each.key
    }
    
}

variable "instance_type" {
    description = "The type of instance to create"
    default     = {
        "dev-server"  = "t3.micro"
        "test-server" = "t3.small"
        "prod-server" = "t3.medium"
    }
}
variable "instance_name" {
    description = "The name of the instance"
    default     = ["dev-server", "test-server", "prod-server"]
}
variable "ami_id" {
    description = "The AMI ID to use for the instance"
    default     = "ami-03bb220679d2049ac"
}
