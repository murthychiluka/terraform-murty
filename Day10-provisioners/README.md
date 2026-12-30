# Terraform Provisioners – Complete Learning Guide

## 1. What are Terraform Provisioners?

Terraform provisioners allow you to execute scripts or commands on a local machine or remote machine during Terraform resource creation or destruction.

In simple terms:

**Terraform Provisioners help you perform additional tasks after or during infrastructure provisioning.**

For example, imagine Terraform creates an EC2 instance in AWS.

After creating the EC2 instance, you might want to:

- Install Docker.
- Install Nginx.
- Copy application files.
- Configure the server.
- Start an application service.

You can use Terraform provisioners to perform these tasks.

However, HashiCorp recommends using provisioners only as a last resort because Terraform cannot fully model or manage the actions performed by arbitrary scripts.

---

## 2. Why do we need Provisioners?

Consider this scenario:

You want to create an EC2 instance using Terraform.

The normal Terraform workflow is:

1. Create an EC2 instance.
2. Configure networking and security groups.
3. Create and attach storage.
4. Make the instance available.

But what if you also want to install software inside the EC2 instance?

Terraform's standard AWS resources create and manage infrastructure. They do not automatically configure the operating system or install your application.

Provisioners can help execute these additional commands.

Example:

```hcl
resource "aws_instance" "web" {
  ami           = "ami-xxxxxxxx"
  instance_type = "t3.micro"

  provisioner "remote-exec" {
    inline = [
      "sudo yum install nginx -y",
      "sudo systemctl start nginx"
    ]
  }
}
```

The example uses a remote provisioner to execute commands on the EC2 instance.

Note: Replace the AMI with a valid AMI for your AWS region. The commands also depend on the operating system.

---

## 3. Types of Terraform Provisioners

Terraform primarily supports three provisioners:

1. local-exec
2. remote-exec
3. file

### 3.1 local-exec Provisioner

The `local-exec` provisioner executes commands on the machine where Terraform is running.

For example:

- Your Windows laptop.
- Your Linux workstation.
- A Jenkins agent.
- A GitHub Actions runner.

It does not execute commands inside the newly created EC2 instance.

**Example:**

```hcl
resource "aws_instance" "web" {
  ami           = "ami-xxxxxxxx"
  instance_type = "t3.micro"

  provisioner "local-exec" {
    command = "echo EC2 instance created successfully"
  }
}
```

When Terraform creates the EC2 instance, it executes the echo command on your local machine.

**Practical example: Save EC2 public IP into a file**

```hcl
resource "aws_instance" "web" {
  ami           = "ami-xxxxxxxx"
  instance_type = "t3.micro"

  provisioner "local-exec" {
    command = "echo ${self.public_ip} >> ec2-ip.txt"
  }
}
```

Here:

- `self` refers to the resource containing the provisioner.
- `self.public_ip` retrieves the EC2 public IP.
- `ec2-ip.txt` is created or updated on the machine running Terraform.

### 3.2 remote-exec Provisioner

The `remote-exec` provisioner executes commands directly on a remote machine.

For example:

- Installing Docker on an EC2 instance.
- Installing Nginx.
- Creating directories.
- Starting application services.

It requires a connection configuration, normally SSH for Linux or WinRM for Windows.

**Example: Install Docker on EC2**

```hcl
resource "aws_instance" "web" {
  ami           = "ami-xxxxxxxx"
  instance_type = "t3.micro"

  key_name = "my-key"

  vpc_security_group_ids = [
    aws_security_group.web_sg.id
  ]

  connection {
    type        = "ssh"
    user        = "ec2-user"
    private_key = file("my-key.pem")
    host        = self.public_ip
  }

  provisioner "remote-exec" {
    inline = [
      "sudo yum update -y",
      "sudo yum install docker -y",
      "sudo systemctl enable docker",
      "sudo systemctl start docker"
    ]
  }
}
```

Explanation:

| Attribute | Purpose |
|---|---|
| `type` | Connection protocol |
| `user` | Remote operating system user |
| `private_key` | SSH private key |
| `host` | Remote machine IP or hostname |
| `inline` | Commands to execute remotely |

**Important:** The security group must permit SSH access from the Terraform execution machine. The EC2 instance must also be reachable over the network.

### 3.3 file Provisioner

The `file` provisioner copies files or directories from the local machine to a remote machine.

For example:

- Copy an application configuration file.
- Upload a shell script.
- Copy an application package.
- Transfer deployment files to an EC2 instance.

**Example: Copy a file to EC2**

```hcl
resource "aws_instance" "web" {
  ami           = "ami-xxxxxxxx"
  instance_type = "t3.micro"

  key_name = "my-key"

  connection {
    type        = "ssh"
    user        = "ec2-user"
    private_key = file("my-key.pem")
    host        = self.public_ip
  }

  provisioner "file" {
    source      = "app.sh"
    destination = "/tmp/app.sh"
  }
}
```

Explanation:

| Attribute | Purpose |
|---|---|
| `source` | Local file or directory |
| `destination` | Remote destination path |

The file provisioner requires a remote connection.

**Copy a directory:**

```hcl
provisioner "file" {
  source      = "application/"
  destination = "/home/ec2-user/application"
}
```

---

## 4. Provisioner Execution Order

Terraform executes provisioners according to their placement inside a resource block.

Example:

```hcl
resource "aws_instance" "web" {
  ami           = "ami-xxxxxxxx"
  instance_type = "t3.micro"

  connection {
    type        = "ssh"
    user        = "ec2-user"
    private_key = file("my-key.pem")
    host        = self.public_ip
  }

  provisioner "file" {
    source      = "app.sh"
    destination = "/tmp/app.sh"
  }

  provisioner "remote-exec" {
    inline = [
      "chmod +x /tmp/app.sh",
      "sudo /tmp/app.sh"
    ]
  }

  provisioner "local-exec" {
    command = "echo Deployment completed"
  }
}
```

Execution sequence:

1. Terraform creates the EC2 instance.
2. Terraform establishes an SSH connection.
3. File provisioner copies `app.sh`.
4. Remote-exec executes the script.
5. Local-exec executes the command on the Terraform machine.

This is useful when one task depends on another.

---

## 5. Creation-Time Provisioners

Creation-time provisioners execute when Terraform creates a resource.

Example:

```hcl
resource "aws_instance" "web" {
  ami           = "ami-xxxxxxxx"
  instance_type = "t3.micro"

  provisioner "local-exec" {
    command = "echo Instance created"
  }
}
```

By default, provisioners are creation-time provisioners.

They execute after the resource has been created.

If a creation-time provisioner fails, Terraform normally marks the resource as tainted so it can be replaced during a subsequent apply.

You can change this behaviour using `on_failure`.

### on_failure argument

Terraform supports two values:

- `fail`
- `continue`

**Example:**

```hcl
provisioner "local-exec" {
  command = "echo Running deployment task"

  on_failure = continue
}
```

Here, Terraform continues even if the provisioner command fails.

Default behaviour:

```hcl
on_failure = fail
```

Use `continue` carefully because it can hide important configuration failures.

---

## 6. Destroy-Time Provisioners

Destroy-time provisioners execute when Terraform destroys a resource.

They are useful for cleanup operations.

For example:

- Remove temporary files.
- Deregister a machine from an external system.
- Perform application cleanup.
- Execute a notification script.

**Example:**

```hcl
resource "aws_instance" "web" {
  ami           = "ami-xxxxxxxx"
  instance_type = "t3.micro"

  provisioner "local-exec" {
    when    = destroy
    command = "echo EC2 instance is being destroyed"
  }
}
```

Here:

```hcl
when = destroy
```

tells Terraform to execute the provisioner during resource destruction.

Important points:

- Destroy-time provisioners execute before the resource is destroyed.
- They do not run when a resource is removed from configuration using `terraform state rm`.
- They do not run when a resource block is removed with `create_before_destroy` lifecycle behaviour.
- If a destroy-time provisioner fails, Terraform reports the failure and the resource may remain.

Do not rely on destroy-time provisioners for critical cleanup. They are not guaranteed to execute in every situation.

---

## 7. Self Object in Provisioners

The `self` object refers to the resource containing the provisioner.

You can use it to access resource attributes.

Example:

```hcl
resource "aws_instance" "web" {
  ami           = "ami-xxxxxxxx"
  instance_type = "t3.micro"

  provisioner "local-exec" {
    command = "echo ${self.public_ip}"
  }
}
```

Here:

```hcl
self.public_ip
```

returns the public IP address of the EC2 instance.

Other examples:

```hcl
self.id
self.private_ip
self.public_dns
```

The available attributes depend on the resource type.

**Important:** Inside a provisioner, use `self` to refer to the containing resource rather than referencing the resource by its own Terraform address, which can create a dependency cycle.

---

## 8. Provisioner Connection Block

The connection block defines how Terraform connects to a remote machine.

Example:

```hcl
connection {
  type        = "ssh"
  user        = "ec2-user"
  private_key = file("my-key.pem")
  host        = self.public_ip
  timeout     = "5m"
}
```

Common connection attributes:

| Attribute | Description |
|---|---|
| `type` | SSH or WinRM |
| `user` | Remote username |
| `host` | Remote hostname or IP |
| `private_key` | SSH private key |
| `password` | Password authentication |
| `port` | Connection port |
| `timeout` | Connection timeout |
| `agent` | Use SSH agent authentication |

You can define the connection block at resource level or inside an individual provisioner.

A resource-level connection block can be shared by multiple provisioners inside that resource.

---

## 9. Complete Practical Example – AWS EC2 with Terraform Provisioners

Let's create an EC2 instance and install Nginx using Terraform.

### Folder structure

```text
terraform-provisioners/
│
├── main.tf
├── variables.tf
├── outputs.tf
├── user-data.sh
└── my-key.pem
```

### main.tf

```hcl
provider "aws" {
  region = "us-east-1"
}

resource "aws_security_group" "web_sg" {
  name = "terraform-provisioner-sg"

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["YOUR_PUBLIC_IP/32"]
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "web" {
  ami                    = var.ami_id
  instance_type          = "t3.micro"
  key_name               = var.key_name
  vpc_security_group_ids = [aws_security_group.web_sg.id]

  connection {
    type        = "ssh"
    user        = "ec2-user"
    private_key = file(var.private_key_path)
    host        = self.public_ip
    timeout     = "5m"
  }

  provisioner "remote-exec" {
    inline = [
      "sudo yum update -y",
      "sudo yum install nginx -y",
      "sudo systemctl enable nginx",
      "sudo systemctl start nginx"
    ]
  }

  provisioner "local-exec" {
    command = "echo EC2 created with IP ${self.public_ip}"
  }
}
```

### variables.tf

```hcl
variable "ami_id" {
  description = "Amazon Linux AMI ID"
  type        = string
}

variable "key_name" {
  description = "Existing AWS EC2 key pair name"
  type        = string
}

variable "private_key_path" {
  description = "Local path to SSH private key"
  type        = string
}
```

### outputs.tf

```hcl
output "ec2_public_ip" {
  value = aws_instance.web.public_ip
}

output "ec2_instance_id" {
  value = aws_instance.web.id
}
```

### Execute Terraform

```bash
terraform init

terraform fmt

terraform validate

terraform plan

terraform apply
```

After successful execution, access the Nginx server using:

```text
http://EC2_PUBLIC_IP
```

Replace `EC2_PUBLIC_IP` with the actual output.

**Note:** This example assumes an Amazon Linux 2023 AMI, an existing EC2 key pair, a valid private key file, and a reachable public IP. Ensure the AMI supports the specified SSH username and that the Terraform machine can reach port 22.

---

## 10. Provisioners vs User Data

This is an important interview topic.

Both Terraform provisioners and EC2 User Data can execute commands on an EC2 instance, but they work differently.

| Feature | Provisioners | EC2 User Data |
|---|---|---|
| Execution | Terraform initiates execution | EC2 instance initialization |
| Execution location | Local or remote | Inside EC2 |
| SSH required | For SSH-based remote provisioners | No |
| Terraform dependency | Directly tied to resource lifecycle | Supplied during instance launch |
| Recommended usage | Last-resort configuration tasks | Bootstrap and initial configuration |

### Example: EC2 User Data

```hcl
resource "aws_instance" "web" {
  ami           = var.ami_id
  instance_type = "t3.micro"

  user_data = <<-EOF
    #!/bin/bash
    dnf install nginx -y
    systemctl enable nginx
    systemctl start nginx
  EOF
}
```

In this example, EC2 executes the user-data script during instance initialization.

For initial EC2 setup, User Data is often preferable to remote-exec because it does not require Terraform to establish an SSH session.

---

## 11. Provisioners vs Configuration Management Tools

Provisioners are not intended to replace dedicated configuration management tools.

| Feature | Terraform Provisioners | Ansible |
|---|---|---|
| Main purpose | Execute scripts and commands | Configure and manage systems |
| Configuration model | Imperative commands | Declarative and procedural tasks |
| Idempotency | Depends on script | Many modules are designed to be idempotent |
| Repeated execution | Usually tied to resource lifecycle | Can rerun configuration |
| Infrastructure provisioning | Terraform's main strength | Can also provision infrastructure |
| Configuration management | Limited | Strong |

For larger environments, consider:

- Ansible
- Chef
- Puppet
- Cloud-init
- AWS Systems Manager

---

## 12. Why HashiCorp Recommends Avoiding Provisioners

Terraform recommends using provisioners only when other alternatives are not available.

Reasons:

1. Terraform cannot fully understand what an arbitrary script changes.
2. Provisioner execution can fail because of SSH connectivity issues.
3. Provisioner actions may not be idempotent.
4. Terraform cannot automatically reverse every change made by a script.
5. Provisioner failures can result in tainted resources.
6. Infrastructure and software configuration become tightly coupled.

### Better alternatives

| Requirement | Recommended alternative |
|---|---|
| Install software during EC2 creation | EC2 User Data / cloud-init |
| Configure multiple servers | Ansible |
| Deploy container applications | Kubernetes / Helm |
| Manage AWS resources | Terraform AWS provider |
| Run commands on AWS instances | AWS Systems Manager |
| Build reusable machine images | Packer |

---

## 13. Common Interview Questions and Answers

### Q1. What are Terraform Provisioners?

Provisioners execute scripts or commands on local or remote machines during resource creation or destruction.

### Q2. What are the three main Terraform provisioners?

- local-exec
- remote-exec
- file

### Q3. What is the difference between local-exec and remote-exec?

`local-exec` executes commands on the machine running Terraform.

`remote-exec` executes commands on a remote machine through a connection such as SSH.

### Q4. What is the purpose of the file provisioner?

It copies files and directories from the local machine to a remote machine.

### Q5. What is a creation-time provisioner?

It executes when Terraform creates a resource. This is the default provisioner behaviour.

### Q6. What is a destroy-time provisioner?

It executes before Terraform destroys the associated resource.

### Q7. What is the purpose of the connection block?

It defines how Terraform connects to a remote machine, including SSH or WinRM credentials and connection settings.

### Q8. What happens if a creation-time provisioner fails?

By default, Terraform reports an error and marks the resource as tainted, making it eligible for replacement during a subsequent apply.

### Q9. What is the purpose of on_failure?

It controls what Terraform does when a provisioner fails.

- `fail`: Terraform reports the failure.
- `continue`: Terraform continues despite the failure.

### Q10. What is the self object?

It refers to the resource containing the provisioner and allows access to its attributes.

### Q11. Can we use provisioners with AWS EC2?

Yes. We can use local-exec, remote-exec, and file provisioners with AWS EC2 resources.

### Q12. Are provisioners idempotent?

Not automatically. Idempotency depends on the commands or scripts being executed.

### Q13. What is the difference between User Data and remote-exec?

User Data runs during EC2 instance initialization. Remote-exec uses a remote connection established by Terraform to execute commands.

### Q14. Can local-exec run commands on an EC2 instance?

No. It runs on the machine executing Terraform. Use remote-exec or another remote execution mechanism for commands on EC2.

### Q15. Can provisioners execute during every terraform apply?

No. Provisioners are normally tied to resource creation or destruction, not every apply. They may execute again if Terraform replaces the resource.

---

## 14. Practical DevOps Use Cases

Here are some real-world scenarios where you may encounter provisioners:

**Scenario 1: EC2 provisioning**

Terraform creates an EC2 instance, and remote-exec installs Docker.

**Scenario 2: Application deployment**

Terraform creates an EC2 instance, file provisioner copies application scripts, and remote-exec executes them.

**Scenario 3: Jenkins pipeline**

Terraform creates infrastructure, and local-exec triggers a local script or command.

**Scenario 4: Cleanup**

A destroy-time provisioner executes a cleanup script before a resource is removed.

**Scenario 5: Configuration management**

Terraform creates EC2 instances, and a separate Ansible playbook configures the operating system and application.

---

## 15. Important Points to Remember

1. Provisioners are used to execute commands or scripts.
2. `local-exec` executes on the Terraform execution machine.
3. `remote-exec` executes on a remote machine.
4. `file` copies files to a remote machine.
5. Remote provisioners require a connection configuration.
6. `self` refers to the resource containing the provisioner.
7. Creation-time provisioners are the default.
8. `when = destroy` specifies destroy-time execution.
9. `on_failure` controls provisioner failure behaviour.
10. HashiCorp recommends provisioners as a last resort.
11. Prefer User Data, cloud-init, Ansible, Packer, or AWS Systems Manager when appropriate.

---

## 16. Official Documentation

- [Terraform Provisioners](https://developer.hashicorp.com/terraform/language/provisioners)
- [Local-exec Provisioner](https://developer.hashicorp.com/terraform/language/provisioners/local-exec)
- [Remote-exec Provisioner](https://developer.hashicorp.com/terraform/language/provisioners/remote-exec)
- [File Provisioner](https://developer.hashicorp.com/terraform/language/provisioners/file)
- [Terraform Connection Block](https://developer.hashicorp.com/terraform/language/resources/provisioners/connection)

---

**Final takeaway:**

Terraform's primary responsibility is infrastructure provisioning. Provisioners provide a way to execute additional commands during resource creation or destruction, but they should generally be used only when better alternatives are unavailable.
