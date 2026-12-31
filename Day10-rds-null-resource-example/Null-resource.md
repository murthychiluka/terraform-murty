# Terraform Null Resource

## 1. What is null_resource?

In Terraform, `null_resource` is a special resource that allows us to execute provisioners or trigger certain actions without creating actual cloud infrastructure.

For example:
- EC2 instance
- S3 bucket
- VPC
- Azure VM

**In simple terms:** `null_resource` is useful when we want Terraform to execute some actions even though we are not creating an actual infrastructure resource.

## 2. Why do we use null_resource?

Suppose we have created an EC2 instance using Terraform.

After creating the EC2 instance, we want to:
- Install software.
- Execute shell scripts.
- Configure an application.
- Copy files to the EC2 instance.
- Run some commands.

We can use `null_resource` with provisioners to perform these activities.

## 3. Basic Example

```hcl
resource "null_resource" "example" {

  provisioner "local-exec" {
    command = "echo Hello Terraform"
  }

}
```

### Explanation

- `null_resource.example`: Creates a logical Terraform resource.
- `local-exec`: Executes a command on the machine where Terraform is running.
- `command`: Specifies the command to execute.

Run:

```bash
terraform init
terraform apply
```

Output:

```text
Hello Terraform
```

Notice that no AWS or Azure infrastructure is created.

## 4. EC2 + null_resource Example

Suppose we want to create an EC2 instance and execute a command after its creation.

```hcl
resource "aws_instance" "web" {

  ami           = "ami-xxxxxxxx"
  instance_type = "t2.micro"

}

resource "null_resource" "configure" {

  depends_on = [aws_instance.web]

  provisioner "local-exec" {
    command = "echo EC2 instance created successfully"
  }

}
```

### Execution Flow

1. Terraform creates the EC2 instance.
2. Terraform waits for the EC2 resource dependency.
3. Terraform executes the null_resource provisioner.
4. The command runs on the local machine.

Note: `depends_on` controls Terraform resource ordering. It does not guarantee that the application inside EC2 is fully ready.

## 5. What are triggers in null_resource?

Triggers are used to determine when Terraform should replace a null_resource.

Normally, Terraform does not execute the provisioner every time we run `terraform apply`.

But what if we want to execute it whenever a particular value changes?

That's where `triggers` comes in.

### Example 1: Using timestamp()

```hcl
resource "null_resource" "example" {

  triggers = {
    always_run = timestamp()
  }

  provisioner "local-exec" {
    command = "echo Running provisioner"
  }

}
```

Explanation:

1. `timestamp()` generates the current timestamp.
2. The timestamp changes between Terraform planning operations.
3. Terraform detects a trigger change.
4. Terraform replaces the null_resource.
5. The provisioner executes again.

### Example 2: Using EC2 instance ID

```hcl
resource "null_resource" "example" {

  triggers = {
    instance_id = aws_instance.web.id
  }

  provisioner "local-exec" {
    command = "echo EC2 instance changed"
  }

}
```

Here, when the EC2 instance ID changes, Terraform replaces the null_resource and executes its provisioner again.

## 6. What is the Terraform State File?

This is an important concept.

Even though null_resource does not create actual infrastructure, Terraform maintains its state.

The state is stored in:

```text
terraform.tfstate
```

### What information is stored?

Terraform maintains information such as:

- Resource type and name.
- Resource ID.
- Trigger values.
- Other resource attributes.

### How does it work?

1. Execute `terraform apply`.
2. Terraform creates the null_resource.
3. Terraform records its information in the state file.
4. During subsequent plans, Terraform compares the configuration with the recorded state.
5. If trigger values change, Terraform identifies that the resource needs replacement.

**Important:** Terraform tracks the null_resource itself, but it does not automatically track or manage external changes performed by its provisioners.

## 7. Difference Between local-exec and remote-exec

| Provisioner | Where does it execute? |
|---|---|
| local-exec | Machine running Terraform |
| remote-exec | Remote machine, such as EC2 |

### local-exec Example

```hcl
provisioner "local-exec" {
  command = "echo Hello"
}
```

Runs locally on the machine where Terraform is executed.

### remote-exec Example

```hcl
provisioner "remote-exec" {
  inline = [
    "sudo apt update",
    "sudo apt install nginx -y"
  ]
}
```

Runs commands on the remote EC2 instance, provided the required connection configuration is supplied.

## 8. null_resource vs terraform_data

Terraform provides another built-in resource called `terraform_data`.

It can be used for similar purposes without installing the `hashicorp/null` provider.

### terraform_data Example

```hcl
resource "terraform_data" "example" {

  triggers_replace = [
    timestamp()
  ]

  provisioner "local-exec" {
    command = "echo Hello Terraform"
  }

}
```

### Comparison

| Feature | null_resource | terraform_data |
|---|---|---|
| Provider | hashicorp/null | Built into Terraform |
| Creates infrastructure | No | No |
| Supports replacement triggers | Yes, through triggers | Yes, through triggers_replace |
| Supports provisioners | Yes | Yes |
| Recommendation | Existing projects | Preferred for new configurations |

## 9. Important Interview Points

1. `null_resource` does not create actual infrastructure.
2. It is commonly used with provisioners.
3. `local-exec` executes commands locally.
4. `remote-exec` executes commands on remote machines.
5. `triggers` determine when Terraform replaces the resource.
6. `depends_on` controls resource execution order.
7. Terraform maintains null_resource information in the state file.
8. Provisioners should generally be a last resort.
9. `terraform_data` is a modern built-in alternative.

## 10. Best Practices

Prefer the following alternatives wherever possible:

- Use EC2 user data or cloud-init for instance bootstrapping.
- Use Ansible or other configuration management tools for software configuration.
- Use native Terraform resources for infrastructure management.
- Use `terraform_data` instead of introducing `null_resource` in new configurations when its functionality is sufficient.

## 11. Quick Revision

**Q1. Does null_resource create an EC2 instance?**

No. It creates only a logical Terraform resource.

**Q2. Does Terraform maintain null_resource in the state file?**

Yes. Terraform records its resource information in `terraform.tfstate`.

**Q3. What is the purpose of triggers?**

To tell Terraform when the null_resource should be replaced.

**Q4. What happens when a trigger changes?**

Terraform replaces the null_resource and executes its creation-time provisioners again.

**Q5. What is the difference between local-exec and remote-exec?**

local-exec runs commands on the local machine, whereas remote-exec runs commands on a remote machine.

**Q6. What is terraform_data?**

It is a built-in Terraform resource that can be used for similar purposes without installing an external provider.

---

**Key Takeaway:**

`null_resource` is a logical resource tracked by Terraform in its state file. It is useful for triggering actions and executing provisioners without creating actual cloud infrastructure.
