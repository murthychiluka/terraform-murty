# Terraform Dynamic Blocks – Complete Learning Guide

## 1. What is a Dynamic Block in Terraform?

A dynamic block in Terraform helps us generate multiple nested configuration blocks dynamically instead of writing each block manually.

In simple terms:

**Dynamic blocks help reduce repetitive Terraform code by generating repeated nested blocks using loops.**

For example, imagine you want to create an AWS Security Group with three inbound rules:

- Port 22 – SSH
- Port 80 – HTTP
- Port 443 – HTTPS

Without dynamic blocks, you need to write three separate `ingress` blocks.

With dynamic blocks, you can define the rules in a variable and generate the ingress blocks automatically.

---

## 2. Why do we need Dynamic Blocks?

Consider the following AWS Security Group configuration.

### Without Dynamic Blocks

```hcl
resource "aws_security_group" "web_sg" {
  name = "web-security-group"

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
```

Here, we have written three separate ingress blocks.

Imagine having 20 or 30 ingress rules. The configuration becomes lengthy and difficult to maintain.

### With Dynamic Blocks

```hcl
resource "aws_security_group" "web_sg" {
  name = "web-security-group"

  dynamic "ingress" {
    for_each = var.ingress_rules

    content {
      from_port   = ingress.value.from_port
      to_port     = ingress.value.to_port
      protocol    = ingress.value.protocol
      cidr_blocks = ingress.value.cidr_blocks
    }
  }
}
```

Now Terraform generates the required ingress blocks based on the values provided in `var.ingress_rules`.

**Main advantage:** We write the configuration once and reuse it for multiple rules.

---

## 3. Understanding Dynamic Block Syntax

Let's understand the syntax.

```hcl
dynamic "ingress" {
  for_each = var.ingress_rules

  content {
    from_port   = ingress.value.from_port
    to_port     = ingress.value.to_port
    protocol    = ingress.value.protocol
    cidr_blocks = ingress.value.cidr_blocks
  }
}
```

There are three important components.

### A. dynamic

The `dynamic` keyword tells Terraform to generate nested blocks dynamically.

```hcl
dynamic "ingress"
```

Here, `ingress` is the name of the nested block Terraform will generate.

### B. for_each

```hcl
for_each = var.ingress_rules
```

It loops through the collection of ingress rules.

For every item in the collection, Terraform generates one ingress block.

### C. content

```hcl
content {
  from_port = ingress.value.from_port
  to_port   = ingress.value.to_port
}
```

The content block defines the configuration of each generated ingress block.

Here:

- `ingress.key` refers to the current key.
- `ingress.value` refers to the current value.

The default iterator name is the dynamic block label (`ingress` in this example).

---

## 4. Complete Practical Example – AWS Security Group

Let's create an AWS Security Group using Terraform dynamic blocks.

### Folder Structure

```text
terraform-dynamic-block/
│
├── main.tf
├── variables.tf
├── terraform.tfvars
└── outputs.tf
```

### Step 1: main.tf

```hcl
provider "aws" {
  region = "us-east-1"
}

resource "aws_security_group" "web_sg" {
  name        = "dynamic-web-security-group"
  description = "Security group using Terraform dynamic blocks"

  dynamic "ingress" {
    for_each = var.ingress_rules

    content {
      from_port   = ingress.value.from_port
      to_port     = ingress.value.to_port
      protocol    = ingress.value.protocol
      cidr_blocks = ingress.value.cidr_blocks
      description = ingress.value.description
    }
  }

  dynamic "egress" {
    for_each = var.egress_rules

    content {
      from_port   = egress.value.from_port
      to_port     = egress.value.to_port
      protocol    = egress.value.protocol
      cidr_blocks = egress.value.cidr_blocks
      description = egress.value.description
    }
  }
}
```

### Step 2: variables.tf

```hcl
variable "ingress_rules" {
  description = "Inbound security group rules"

  type = list(object({
    from_port   = number
    to_port     = number
    protocol    = string
    cidr_blocks = list(string)
    description = string
  }))
}

variable "egress_rules" {
  description = "Outbound security group rules"

  type = list(object({
    from_port   = number
    to_port     = number
    protocol    = string
    cidr_blocks = list(string)
    description = string
  }))
}
```

### Step 3: terraform.tfvars

```hcl
ingress_rules = [
  {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["YOUR_PUBLIC_IP/32"]
    description = "SSH access"
  },
  {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTP access"
  },
  {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTPS access"
  }
]

egress_rules = [
  {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic"
  }
]
```

### Step 4: outputs.tf

```hcl
output "security_group_id" {
  value = aws_security_group.web_sg.id
}

output "security_group_name" {
  value = aws_security_group.web_sg.name
}
```

### Step 5: Execute Terraform

```bash
terraform init

terraform fmt

terraform validate

terraform plan

terraform apply
```

Terraform will dynamically generate:

- Three ingress blocks.
- One egress block.

You don't need to manually write each ingress or egress block.

**Note:** The example uses the inline ingress and egress rules supported by the AWS Security Group resource schema. For production configurations, consider using separate `aws_vpc_security_group_ingress_rule` and `aws_vpc_security_group_egress_rule` resources for individual rule management, rather than mixing inline and standalone rule management.

---

## 5. Dynamic Block with Custom Iterator

By default, Terraform uses the dynamic block label as the iterator name.

For example:

```hcl
dynamic "ingress" {
  for_each = var.ingress_rules

  content {
    from_port = ingress.value.from_port
  }
}
```

Here, `ingress` is the default iterator.

However, you can define your own iterator name using the `iterator` argument.

Example:

```hcl
dynamic "ingress" {
  for_each = var.ingress_rules

  iterator = rule

  content {
    from_port   = rule.value.from_port
    to_port     = rule.value.to_port
    protocol    = rule.value.protocol
    cidr_blocks = rule.value.cidr_blocks
  }
}
```

Now:

- `rule.key` refers to the current key.
- `rule.value` refers to the current value.

**Why use a custom iterator?**

It improves readability, especially when you have nested dynamic blocks.

---

## 6. Dynamic Blocks with Maps

Dynamic blocks can also work with maps.

Example:

### variables.tf

```hcl
variable "ingress_rules" {
  type = map(object({
    port        = number
    protocol    = string
    cidr_blocks = list(string)
  }))
}
```

### terraform.tfvars

```hcl
ingress_rules = {
  ssh = {
    port        = 22
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  http = {
    port        = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  https = {
    port        = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
```

### main.tf

```hcl
resource "aws_security_group" "web_sg" {
  name = "web-security-group"

  dynamic "ingress" {
    for_each = var.ingress_rules

    iterator = rule

    content {
      from_port   = rule.value.port
      to_port     = rule.value.port
      protocol    = rule.value.protocol
      cidr_blocks = rule.value.cidr_blocks
      description = rule.key
    }
  }
}
```

Here, `rule.key` provides the map key, such as `ssh`, `http`, or `https`.

---

## 7. Dynamic Blocks with Nested Dynamic Blocks

Dynamic blocks can also generate nested blocks.

For example, imagine an AWS resource with a parent configuration containing multiple nested configurations.

Conceptual example:

```hcl
dynamic "example" {
  for_each = var.examples

  content {
    name = example.value.name

    dynamic "setting" {
      for_each = example.value.settings

      content {
        key   = setting.value.key
        value = setting.value.value
      }
    }
  }
}
```

Here:

1. The outer dynamic block generates multiple `example` blocks.
2. The inner dynamic block generates multiple `setting` blocks inside each example.
3. Each inner block uses the settings belonging to its parent example.

Nested dynamic blocks are useful when resource schemas contain multiple levels of nested blocks.

---

## 8. Dynamic Blocks vs for_each

This is one of the most important Terraform interview questions.

Although both use iteration, they serve different purposes.

| Feature | Dynamic Block | for_each Meta-Argument |
|---|---|---|
| Purpose | Generates nested blocks | Creates multiple resource or module instances |
| Scope | Inside a resource, data source, provider, or provisioner block where supported | Resource or module block |
| Creates separate resources? | No | Yes, when used with resources or modules |
| State management | Does not create independent resource addresses | Each resource instance has its own address |
| Example | Multiple ingress rules | Multiple EC2 instances |

### Example: Dynamic Block

```hcl
resource "aws_security_group" "web_sg" {
  name = "web-sg"

  dynamic "ingress" {
    for_each = var.ingress_rules

    content {
      from_port = ingress.value.port
      to_port   = ingress.value.port
      protocol  = "tcp"
    }
  }
}
```

This creates one Security Group resource with multiple nested ingress blocks.

### Example: for_each Meta-Argument

```hcl
resource "aws_instance" "web" {
  for_each = toset(["dev", "qa", "prod"])

  ami           = var.ami_id
  instance_type = "t3.micro"

  tags = {
    Name = each.key
  }
}
```

This creates three separate EC2 instances:

```text
aws_instance.web["dev"]
aws_instance.web["qa"]
aws_instance.web["prod"]
```

**Remember:**

- Dynamic block = Multiple nested blocks inside one resource.
- for_each = Multiple resource or module instances.

---

## 9. Dynamic Blocks vs count

`count` is another Terraform meta-argument used to create multiple instances of resources or modules.

| Feature | Dynamic Block | count |
|---|---|---|
| Main purpose | Generate nested blocks | Create multiple resource/module instances |
| Iteration | Collection using for_each | Numeric count |
| Independent resource instances | No | Yes |
| Example | Multiple Security Group rules | Multiple EC2 instances |

Example using count:

```hcl
resource "aws_instance" "web" {
  count = 3

  ami           = var.ami_id
  instance_type = "t3.micro"
}
```

This creates three separate EC2 instances.

---

## 10. Optional Nested Blocks Using Dynamic Blocks

Dynamic blocks are useful when you want to generate a nested block only when a condition is met.

Example:

```hcl
variable "enable_ingress" {
  type    = bool
  default = true
}

resource "aws_security_group" "web_sg" {
  name = "conditional-web-sg"

  dynamic "ingress" {
    for_each = var.enable_ingress ? [1] : []

    content {
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }
}
```

Explanation:

If `enable_ingress = true`, Terraform generates one ingress block.

If `enable_ingress = false`, Terraform generates zero ingress blocks.

This is useful for optional configurations.

---

## 11. Important Dynamic Block Arguments

| Argument | Purpose |
|---|---|
| `dynamic` | Defines the nested block to generate |
| `for_each` | Collection used to generate blocks |
| `iterator` | Custom name for the current iteration |
| `content` | Defines the generated block's attributes |
| `labels` | Optional list of labels for generated blocks when the nested block schema requires labels |

### Example with labels

```hcl
dynamic "example" {
  for_each = var.example_rules

  labels = [example.key]

  content {
    value = example.value
  }
}
```

Use `labels` only when the nested block schema expects labels.

---

## 12. Limitations and Best Practices

### Limitations

1. Dynamic blocks can generate only nested blocks supported by the underlying provider schema.
2. They cannot generate arbitrary Terraform meta-arguments such as `lifecycle` or `provisioner`.
3. They can make code harder to understand if overused.
4. Dynamic blocks do not create independently managed Terraform resources.
5. The collection supplied to `for_each` must be known when Terraform needs to expand the configuration during planning.

### Best Practices

1. Use dynamic blocks when you have repetitive nested configuration.
2. Keep input variables structured using object types.
3. Use meaningful variable names.
4. Use custom iterators for better readability when needed.
5. Avoid unnecessary nested dynamic blocks.
6. Use `for_each` instead when you need independent resource instances.
7. Keep security-sensitive rules restrictive and review the generated plan.

---

## 13. Common Interview Questions and Answers

### Q1. What is a dynamic block in Terraform?

A dynamic block generates multiple nested configuration blocks using a collection and a `for_each` expression.

### Q2. Why do we use dynamic blocks?

To reduce repetitive code and make Terraform configurations reusable and easier to maintain.

### Q3. What is the difference between dynamic block and for_each?

Dynamic blocks generate nested blocks inside a resource. The `for_each` meta-argument creates multiple resource or module instances.

### Q4. Can we use dynamic blocks inside an AWS Security Group?

Yes. We can use them to generate multiple ingress and egress nested blocks, provided the resource schema supports those blocks.

### Q5. What is the purpose of the content block?

It defines the configuration of each nested block generated by the dynamic block.

### Q6. What is the purpose of iterator?

It defines the name used to access the current item in the iteration.

### Q7. Is iterator mandatory?

No. Terraform uses the dynamic block label as the default iterator name.

### Q8. Can dynamic blocks be nested?

Yes. We can use dynamic blocks inside other dynamic blocks when the provider resource schema supports the corresponding nested structure.

### Q9. Can dynamic blocks create multiple EC2 instances?

No. Dynamic blocks generate nested configuration blocks, not independent EC2 resource instances. Use `count` or `for_each` at the resource level.

### Q10. Can dynamic blocks be used with lists and maps?

Yes. They support collections such as lists, maps, sets, and other suitable `for_each` expressions.

### Q11. Can we conditionally generate a nested block?

Yes. Use a conditional expression that returns a collection containing an item when enabled and an empty collection when disabled.

### Q12. Can dynamic blocks generate lifecycle blocks?

No. Terraform does not allow dynamic blocks to generate meta-argument blocks such as `lifecycle` and `provisioner`.

### Q13. What is the difference between ingress and dynamic ingress?

`ingress` is a normal nested block. `dynamic "ingress"` is a Terraform construct that generates one or more normal ingress blocks.

### Q14. Does a dynamic block create a separate Terraform state resource?

No. Its generated nested blocks are part of the parent resource's configuration and state.

### Q15. When should you avoid dynamic blocks?

Avoid them when the configuration is simple, when they make code difficult to read, or when you actually need independently managed resources.

---

## 14. Real-World DevOps Use Cases

| Use case | How dynamic blocks help |
|---|---|
| AWS Security Groups | Generate multiple ingress and egress rules |
| AWS IAM policies | Generate repeated policy statement blocks |
| AWS Launch Templates | Generate multiple block-device mappings |
| AWS LB listeners | Generate nested configuration where supported |
| AWS Network ACLs | Generate multiple rule blocks |
| Terraform reusable modules | Accept flexible nested configuration through input variables |

Always verify that the specific provider resource supports the nested block you want to generate.

---

## 15. Quick Revision Cheat Sheet

| Concept | Remember |
|---|---|
| Dynamic block | Generates nested blocks |
| `for_each` | Iterates over a collection |
| `content` | Defines each generated block |
| `iterator` | Custom iteration variable |
| `iterator.key` | Current key |
| `iterator.value` | Current value |
| `labels` | Optional generated block labels |
| `count` | Creates multiple resource/module instances |
| Resource-level `for_each` | Creates multiple resource/module instances |
| Dynamic block | Does not create separate resources |

**The most important interview takeaway:**

Dynamic blocks reduce repetitive nested configuration code. For example, instead of manually writing 10 ingress blocks in an AWS Security Group, we can define 10 rules in a variable and use one dynamic block to generate them.

---

## 16. Official Documentation

- [Terraform Dynamic Blocks](https://developer.hashicorp.com/terraform/language/expressions/dynamic-blocks)
- [Terraform for_each Meta-Argument](https://developer.hashicorp.com/terraform/language/meta-arguments/for_each)
- [Terraform count Meta-Argument](https://developer.hashicorp.com/terraform/language/meta-arguments/count)
- [Terraform Input Variables](https://developer.hashicorp.com/terraform/language/values/variables)
