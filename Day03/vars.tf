variable "ami_id" {
  description = "The AMI ID to use for the EC2 instance"
  type        = string
  default     = "" # Replace with a valid AMI ID for your region
}
variable "instance_type" {
  description = "The type of instance to use"
  type        = string
  default     = ""
}
variable "vpc_cidr" {
  description = "The CIDR block for the VPC"
  type        = string
  default     = ""
}
variable "subnet_cidr" {
  description = "The CIDR block for the subnet"
  type        = string
  default     = ""
}

variable "tags" {
  description = "A map of tags to assign to resources"
  type        = map(string)
  default     = {
    Environment = ""
    Project     = ""
  }
}
variable "egress_cidr" {
  description = "The CIDR block for egress traffic"
  type        = string
  
}
