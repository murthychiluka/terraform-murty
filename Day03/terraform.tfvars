ami_id = "ami-03bb220679d2049ac"
instance_type = "t3.micro"
vpc_cidr = "10.0.0.0/16"
subnet_cidr = "10.0.1.0/24"
egress_cidr = "0.0.0.0/0"
tags = {
  Environment = "dev"
  Project     = "MyProject"
}
