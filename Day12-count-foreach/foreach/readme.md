# Terraform: count vs for_each

## 1. Introduction

In Terraform, `count` and `for_each` are meta-arguments used to create multiple instances of the same resource or module.

Instead of writing multiple resource blocks, we can use `count` or `for_each` to create multiple resources dynamically.

For example, suppose we want to create three EC2 instances:

- dev-server
- test-server
- prod-server

We can achieve this using either `count` or `for_each`.

---

## 2. What is count?

`count` is a Terraform meta-argument used to create multiple instances of a resource based on a numerical value.

### Example 1: Creating three EC2 instances

```hcl
resource "aws_instance" "myinstance" {

  count         = 3
  ami           = var.ami_id
  instance_type = "t3.micro"

  tags = {
    Name = "server-${count.index}"
  }

}

variable "ami_id" {
  default = "ami-03bb220679d2049ac"
}
```

### Explanation

- `count = 3`: Creates three EC2 instances.
- `count.index`: Provides the index of each instance.
- Index starts from `0`.

### Expected resources

```text
aws_instance.myinstance[0]
aws_instance.myinstance[1]
aws_instance.myinstance[2]
```

### Expected names

| count.index | EC2 Name |
|---|---|
| 0 | server-0 |
| 1 | server-1 |
| 2 | server-2 |

### Example 2: Using count with a list

```hcl
variable "instance_names" {
  default = [
    "dev-server",
    "test-server",
    "prod-server"
  ]
}

resource "aws_instance" "myinstance" {

  count         = length(var.instance_names)
  ami           = var.ami_id
  instance_type = "t3.micro"

  tags = {
    Name = var.instance_names[count.index]
  }

}
```

Here:

- `length()` calculates the number of elements in the list.
- `count` creates that many EC2 instances.
- `count.index` accesses the corresponding list element.

---

## 3. What is for_each?

`for_each` is a Terraform meta-argument used to create multiple instances of a resource using a map or a set of strings.

Unlike `count`, it identifies resources using meaningful keys instead of numerical indexes.

### Example 1: Using for_each with a set

```hcl
resource "aws_instance" "myinstance" {

  for_each = toset([
    "dev-server",
    "test-server",
    "prod-server"
  ])

  ami           = var.ami_id
  instance_type = "t3.micro"

  tags = {
    Name = each.key
  }

}
```

### Explanation

- `for_each`: Iterates through the set.
- `toset()`: Converts a list into a set of unique strings.
- `each.key`: Represents the current set element.
- `each.value`: Also represents the current set element when using a set of strings.

### Expected resources

```text
aws_instance.myinstance["dev-server"]
aws_instance.myinstance["test-server"]
aws_instance.myinstance["prod-server"]
```

---

## 4. for_each with a map

This is a very useful real-world example.

Suppose we want to create three EC2 instances with different instance types.

```hcl
variable "instance_type" {

  default = {
    "dev-server"  = "t3.micro"
    "test-server" = "t3.small"
    "prod-server" = "t3.medium"
  }

}

variable "ami_id" {
  default = "ami-03bb220679d2049ac"
}

resource "aws_instance" "myinstance" {

  for_each = var.instance_type

  ami           = var.ami_id
  instance_type = each.value

  tags = {
    Name = each.key
  }

}
```

### Explanation

Here:

- `each.key` represents the map key.
- `each.value` represents the corresponding map value.

### Expected output

| each.key | each.value | EC2 Name |
|---|---|---|
| dev-server | t3.micro | dev-server |
| test-server | t3.small | test-server |
| prod-server | t3.medium | prod-server |

### Resource addresses

```text
aws_instance.myinstance["dev-server"]
aws_instance.myinstance["test-server"]
aws_instance.myinstance["prod-server"]
```

**Important:** When using a map, `each.key` and `each.value` have different meanings.

---

## 5. Difference between count and for_each

| Feature | count | for_each |
|---|---|---|
| Input | Number | Map or set of strings |
| Identification | Numeric index | Meaningful key |
| Reference | count.index | each.key / each.value |
| Resource address | [0], [1], [2] | ["dev"], ["test"] |
| Best suited for | Similar resources | Resources with distinct identities |
| Ordering sensitivity | Yes, when using lists | No, based on map/set keys |

---

## 6. Important: What happens when we remove an element?

This is one of the most important differences.

### Scenario using count

Initially:

```hcl
variable "instance_names" {
  default = [
    "dev-server",
    "test-server",
    "prod-server"
  ]
}
```

Terraform creates:

```text
[0] = dev-server
[1] = test-server
[2] = prod-server
```

Now remove `test-server`:

```hcl
variable "instance_names" {
  default = [
    "dev-server",
    "prod-server"
  ]
}
```

Terraform now expects:

```text
[0] = dev-server
[1] = prod-server
```

Terraform compares the resources by their numerical indexes.

The existing resource at index 1 previously represented `test-server`, but now represents `prod-server`.

**Result:** Terraform may update the existing resource at index 1 or replace it if the changed attributes require replacement. The old resource at index 2 will be destroyed.

This can cause unnecessary resource changes.

### Scenario using for_each

Initially:

```hcl
for_each = toset([
  "dev-server",
  "test-server",
  "prod-server"
])
```

Terraform creates:

```text
["dev-server"]
["test-server"]
["prod-server"]
```

Now remove `test-server`:

```hcl
for_each = toset([
  "dev-server",
  "prod-server"
])
```

Terraform identifies resources by their keys.

**Result:**
- dev-server remains unchanged.
- prod-server remains unchanged.
- test-server is destroyed.

This is why `for_each` is generally safer when resources have distinct identities.

---

## 7. When should we use count?

Use `count` when:

1. You want to create a fixed number of similar resources.
2. Resources do not have distinct identities.
3. You want to create an optional resource using 0 or 1.

### Example: Optional resource

```hcl
variable "create_instance" {
  default = true
}

resource "aws_instance" "example" {

  count         = var.create_instance ? 1 : 0
  ami           = var.ami_id
  instance_type = "t3.micro"

}
```

If `create_instance = true`, one instance is created.

If `create_instance = false`, no instance is created.

---

## 8. When should we use for_each?

Use `for_each` when:

1. Resources have unique names or identities.
2. Different resources need different configurations.
3. You want to add or remove individual resources without shifting numerical indexes.
4. You are working with maps or sets of strings.

Example use cases:

- Multiple EC2 instances with different instance types.
- Multiple S3 buckets.
- Multiple IAM users.
- Multiple security group rules.

---

## 9. Important Terraform Commands

Initialize Terraform:

```bash
terraform init
```

Validate configuration:

```bash
terraform validate
```

Check execution plan:

```bash
terraform plan
```

Create resources:

```bash
terraform apply
```

Check state:

```bash
terraform state list
```

Destroy resources:

```bash
terraform destroy
```

---

## 10. Important Interview Questions

### Q1. What is count in Terraform?

`count` is a meta-argument used to create multiple instances of a resource based on a numerical value.

### Q2. What is for_each in Terraform?

`for_each` is a meta-argument used to create multiple resource instances using a map or set of strings.

### Q3. What is count.index?

It represents the numerical index of the current resource instance. It starts from zero.

### Q4. What is each.key?

It represents the current key in a map or the current element in a set of strings.

### Q5. What is each.value?

It represents the value associated with the current map key. For a set of strings, it is the same as `each.key`.

### Q6. Can we use a list directly with for_each?

No. Convert a list of strings into a set using `toset()` or use a map.

Example:

```hcl
for_each = toset(["dev", "test", "prod"])
```

### Q7. Which is better: count or for_each?

Neither is universally better.

- Use `count` for simple numerical repetition or optional resources.
- Use `for_each` when resources have meaningful individual identities.

### Q8. What happens if we remove an element from a for_each map?

Terraform destroys the resource associated with the removed key while keeping resources associated with the remaining keys.

### Q9. Can we use count and for_each together in the same resource block?

No. Terraform does not allow both meta-arguments in the same resource block.

---

## 11. Quick Revision

**count:**

```hcl
count = 3

tags = {
  Name = "server-${count.index}"
}
```

Creates resources identified by numerical indexes.

**for_each:**

```hcl
for_each = toset(["dev", "test", "prod"])

tags = {
  Name = each.key
}
```

Creates resources identified by meaningful keys.

**My recommendation:** In real-world Terraform projects, prefer `for_each` when managing multiple independently identifiable resources, such as development, testing, and production EC2 instances.

Remember:

`count` = Numeric index-based resource creation.

`for_each` = Key-based resource creation.
