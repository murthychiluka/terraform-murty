

# Terraform Data Block

## 1. What is a Data Block in Terraform?

A **Data Block** in Terraform is used to fetch information about existing infrastructure resources.

In simple terms:

- `resource` block → Creates or manages infrastructure.
- `data` block → Reads information about existing infrastructure.

For example, suppose an AWS account already has a default VPC.

Instead of creating another VPC, we can use a Terraform data block to retrieve information about the existing default VPC.

We can then use that information to create other resources such as EC2 instances.

---

## 2. Syntax of a Data Block

```hcl
data "PROVIDER_RESOURCE_TYPE" "LOCAL_NAME" {
  # Filtering arguments
}
```

Example:

```hcl
data "aws_vpc" "default" {
  default = true
}
```

Explanation:

| Element | Meaning |
|---|---|
| `data` | Declares a data source |
| `aws_vpc` | AWS VPC data source |
| `default` | Local name given to this data source |
| `default = true` | Finds the default VPC |

**Important:** `default` is a local Terraform name here. It is not the actual VPC ID.

---

## 3. Practical Example: Fetch Default VPC and Create EC2

### Scenario

Assume:
- AWS already has a default VPC.
- The default VPC contains one or more subnets.
- We want to create an EC2 instance inside one of those subnets.

### Incorrect Code

```hcl
data "aws_vpc" "default" {
  default = true
}

resource "aws_instance" "example" {
  ami           = "ami-08ee1453725d19cdb"
  instance_type = "t2.micro"

  subnet_id = data.aws_vpc.default.id
}
```

### What is wrong?

The problem is this line:

```hcl
subnet_id = data.aws_vpc.default.id
```

`data.aws_vpc.default.id` returns a VPC ID.

However, the EC2 resource's `subnet_id` argument expects a Subnet ID.

For example:

```text
VPC ID     = vpc-0123456789abcdef0
Subnet ID  = subnet-0123456789abcdef0
```

A VPC ID cannot be assigned to a subnet ID.

---

## 4. Corrected Terraform Code

We need two data blocks:

1. Fetch the default VPC.
2. Fetch a subnet belonging to that VPC.

Then use the subnet ID to create the EC2 instance.

```hcl
# Fetch the default VPC
data "aws_vpc" "default" {
  default = true
}

# Fetch a subnet from the default VPC
data "aws_subnet" "default" {
  vpc_id = data.aws_vpc.default.id

  default_for_az = true
}

# Create EC2 instance
resource "aws_instance" "example" {
  ami           = "ami-08ee1453725d19cdb"
  instance_type = "t2.micro"

  subnet_id = data.aws_subnet.default.id
}
```

### Explanation

**Step 1: Fetch the default VPC**

```hcl
data "aws_vpc" "default" {
  default = true
}
```

Terraform searches for the existing default VPC.

**Step 2: Fetch a subnet**

```hcl
data "aws_subnet" "default" {
  vpc_id = data.aws_vpc.default.id

  default_for_az = true
}
```

Here:

- `vpc_id` filters subnets belonging to the default VPC.
- `default_for_az = true` selects a default subnet for an Availability Zone.

The data source expects a single matching subnet. If multiple subnets match, this can cause an ambiguity error. In that case, use a more specific filter, such as an Availability Zone.

**Step 3: Create EC2**

```hcl
resource "aws_instance" "example" {
  ami           = "ami-08ee1453725d19cdb"
  instance_type = "t2.micro"

  subnet_id = data.aws_subnet.default.id
}
```

Now Terraform passes the actual subnet ID to EC2.

---

## 5. Understanding Data Source References

Terraform uses the following syntax to reference a data source:

```hcl
data.<resource_type>.<local_name>.<attribute>
```

Example:

```hcl
data.aws_vpc.default.id
```

Breakdown:

| Part | Meaning |
|---|---|
| `data` | Data source reference |
| `aws_vpc` | Resource type |
| `default` | Local name |
| `id` | Attribute being retrieved |

Similarly:

```hcl
data.aws_subnet.default.id
```

Returns the subnet ID.

---

## 6. Resource Block vs Data Block

| Feature | Resource Block | Data Block |
|---|---|---|
| Purpose | Creates or manages infrastructure | Reads existing infrastructure |
| Syntax | `resource` | `data` |
| Creates new resources | Yes, when applicable | No |
| Example | `aws_instance` | `aws_vpc` |
| State | Tracks managed resource | Tracks the data source result |

### Simple Example

Resource block:

```hcl
resource "aws_s3_bucket" "example" {
  bucket = "my-unique-demo-bucket-12345"
}
```

This creates an S3 bucket.

Data block:

```hcl
data "aws_s3_bucket" "existing" {
  bucket = "my-existing-bucket-name"
}
```

This retrieves information about an existing S3 bucket. It does not create another bucket.

---

## 7. When Do We Use Data Blocks?

Data blocks are useful in real-world Terraform projects.

Examples:

1. Fetch an existing VPC.
2. Fetch existing subnets.
3. Retrieve the latest Amazon Linux AMI.
4. Retrieve an existing IAM policy.
5. Retrieve an existing Route 53 hosted zone.
6. Retrieve existing AWS account information.
7. Reuse infrastructure created by another Terraform project.

### Example: Fetch Latest Amazon Linux AMI

Instead of hardcoding an AMI ID, we can dynamically fetch the latest matching Amazon Linux 2023 AMI.

```hcl
data "aws_ami" "amazon_linux" {
  most_recent = true

  owners = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_instance" "example" {
  ami           = data.aws_ami.amazon_linux.id
  instance_type = "t2.micro"
}
```

Here Terraform retrieves a matching AMI and uses its ID while creating the EC2 instance.

---

## 8. Important Points to Remember

- Data blocks do not create new infrastructure.
- They fetch information about existing infrastructure.
- Data source results can be referenced in resource blocks.
- Data sources can help avoid hardcoding IDs.
- The data source must return a valid matching resource.
- A data source that expects one result can fail if multiple resources match.
- The AWS provider must be configured with the correct region.

---

## 9. Terraform Commands

Initialize Terraform:

```bash
terraform init
```

Validate the configuration:

```bash
terraform validate
```

Preview infrastructure changes:

```bash
terraform plan
```

Create the EC2 instance:

```bash
terraform apply
```

Destroy the resources managed by this configuration:

```bash
terraform destroy
```

Note: Destroying this configuration removes the EC2 instance managed by Terraform. The existing default VPC and subnet fetched through data blocks are not destroyed.

---

## 10. Interview Questions

**Q1. What is a Terraform data block?**

A data block retrieves information about existing infrastructure without creating or managing that infrastructure as a new resource.

**Q2. What is the difference between resource and data blocks?**

A resource block creates or manages infrastructure, whereas a data block reads existing infrastructure information.

**Q3. Can we reference a data block inside a resource block?**

Yes. For example:

```hcl
ami = data.aws_ami.amazon_linux.id
```

**Q4. Why did the original EC2 code fail?**

Because the `subnet_id` argument expects a subnet ID, but the code supplied a VPC ID.

**Q5. Can we use data blocks to retrieve an existing VPC created manually through the AWS Console?**

Yes. Terraform can retrieve existing resources created manually or by another infrastructure-management process, provided the data source can identify them.

**Q6. Does Terraform destroy resources fetched using data blocks?**

No. Data blocks only read information. Terraform does not destroy those existing resources through the data block.

---

## 11. Final Takeaway

Remember this simple concept:

```text
RESOURCE BLOCK
     |
     v
Create or manage infrastructure

DATA BLOCK
     |
     v
Fetch existing infrastructure information
```

**Real-world understanding:**

Suppose your organization already has a VPC created by the networking team.

Your responsibility is to deploy EC2 instances inside that VPC.

Instead of creating another VPC, you can use Terraform data blocks to fetch the existing VPC and subnet IDs and reuse them in your EC2 configuration.

This is one of the important use cases of Terraform data sources in modular and enterprise infrastructure projects.

