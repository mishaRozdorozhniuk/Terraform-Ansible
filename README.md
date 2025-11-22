# Terraform + Ansible: Deploying Nginx on EC2

## Project overview

This repository demonstrates an end-to-end deployment of a simple web stack in AWS using Terraform and Ansible.

- **Terraform** provisions two EC2 instances plus a security group with the necessary rules.
- **Ansible** connects to the created instances, installs Docker and Docker Compose, and runs an Nginx container with `docker-compose.yml`.
- As a result, browsing to the public IPs of the EC2 instances shows the default Nginx page.

The repo can be used as a reference implementation or homework/lab submission for the _“Terraform + Ansible”_ topic.

---

## Terraform infrastructure

Key files:

- **`terraform.tf`** – provider initialization and backend configuration.
- **`variables.tf`** – parameters for region, instance type, AMI, key pair, and allowed IPs.
- **`ec2.tf`** – EC2 instances and the security group definition.

### Variables (`variables.tf`)

- **`aws_region`** – AWS region, default `eu-central-1`.
- **`vpc_cidr`, `vpc_pub_cidr`** – CIDRs for the VPC and the public subnet (ready to be wired in if needed).
- **`ami`** – AMI ID used for the EC2 instances (Ubuntu-based in the current example).
- **`instance_type`** – instance type, default `t3.micro`.
- **`list_of_open_ports`** – helper list with ports that may be exposed to the internet.
- **`my_public_ip`** – CIDR that is allowed to reach SSH (port 22).
- **`key_name`** – name of the AWS key pair used for SSH access, default `ssh`.

### EC2 instances and security group (`ec2.tf`)

The module creates:

- **Two EC2 instances**: `aws_instance.my-ec2-1` and `aws_instance.my-ec2-2`.

  - They reuse the `ami`, `instance_type`, and `key_name` variables.
  - Both are attached to `aws_security_group.my_sg`.
  - `create_before_destroy = true` prevents downtime during updates.

- **Security group `aws_security_group.my_sg`** with the following rules:

  - **Ingress 22/tcp** – SSH limited to `var.my_public_ip`.
  - **Ingress 80/tcp** – HTTP allowed from anywhere (`0.0.0.0/0`).
  - **Egress any** – unrestricted outbound access.

### Example key pair lifecycle

![Key pair lifecycle](img/add-key-pair-and-recreate-it-with-zerodown-using-terrrafrom-lifycycle.png)

The screenshot shows how Terraform lifecycle rules help rotate keys without downtime.

---

## Ansible layer

Ansible configures the EC2 instances created by Terraform so they act as web servers.

Key files:

- **`ansible/inventory.ini`** – hosts and SSH settings.
- **`ansible/ansible.cfg`** – base Ansible configuration.
- **`ansible/playbook.yaml`** – installs Docker, Docker Compose, and launches Nginx.

### Inventory (`ansible/inventory.ini`)

```ini
[webservers]
3.66.224.2
3.75.218.2

[all:vars]
ansible_user=ec2-user
ansible_ssh_private_key_file=~/Downloads/ssh.pem
```

- The group **`webservers`** contains the public IPs of both EC2 instances.
- All hosts share the SSH user `ec2-user` and the private key path `~/Downloads/ssh.pem`.

### Ansible configuration (`ansible/ansible.cfg`)

```ini
[defaults]
host_key_checking = False
interpreter_python = auto_silent
```

- Host key verification is disabled to avoid prompts during demos.
- `auto_silent` lets Ansible pick the first available Python interpreter.

### Playbook (`ansible/playbook.yaml`)

The playbook performs the following steps:

1. Update the APT package cache.
2. Install Docker (`docker.io`).
3. Install Docker Compose (`docker-compose`).
4. Copy the local `docker-compose.yml` to `/home/ubuntu/docker-compose.yml` on each EC2 host.
5. Run `docker-compose up -d` and keep Nginx running in the background.

---

## Docker Compose

`docker-compose.yml` describes a tiny Nginx service:

```yaml
version: '3.8'
services:
  nginx:
    image: nginx:latest
    ports:
      - '80:80'
    restart: always
```

- Runs the official `nginx:latest` container.
- Binds host port 80 to the container’s port 80.
- Restarts automatically if the container crashes.

---

## Submission checklist

The repository already contains everything requested in the original assignment format.

### 1. Terraform code for the entire infrastructure

Provided in:

- `terraform.tf`
- `variables.tf`
- `ec2.tf`

### 2. Ansible inventory

Located at `ansible/inventory.ini`:

```ini
[webservers]
3.66.224.2
3.75.218.2

[all:vars]
ansible_user=ec2-user
ansible_ssh_private_key_file=~/Downloads/ssh.pem
```

### 3. Ansible playbook

`ansible/playbook.yaml` installs Docker/Docker Compose, copies the compose file, and brings Nginx up on all hosts in the `webservers` group.

### 4. Deployment screenshots

All screenshots are stored in the `img/` directory and summarized below.

#### 4.1 Terraform provisioning

- **Key pair rotation without downtime**  
  ![Key pair lifecycle](img/add-key-pair-and-recreate-it-with-zerodown-using-terrrafrom-lifycycle.png)

- **Two EC2 instances created**  
  ![2 EC2 instances created](img/success-created-2-ec2-instances.png)

#### 4.2 Ansible execution

- **Ping all hosts (`ansible -i inventory.ini all -m ping`)**  
  ![Ansible ping all](img/sucess-ansible-i-inventory-ini-all-ping-pong.png)

- **Packages installed on the hosts**  
  ![Ansible install to host](img/success-ansible-install-to-host.png)

- **Playbook run**  
  ![Ansible run playbook](img/success-ansible-run-playbook.png)

#### 4.3 Result validation

- **Nginx served over HTTP (host 1)**  
  ![Nginx works 1](img/success-show-nginx-work-by-http:ip.png)

- **Nginx served over HTTP (host 2)**  
  ![Nginx works 2](img/success-show-nginx-work-by-http:ip-2.png)

### 5. Destroy screenshots

Add any required proof of `terraform destroy` or manual cleanup here (use the images in `img/` or add new ones).

---

## How to run everything

```bash
cd Terraform-Ansible
terraform init
terraform apply   # creates EC2 and the security group

cd ansible
ansible -i inventory.ini all -m ping
ansible-playbook -i inventory.ini playbook.yaml
```

Once provisioning finishes, open `http://<public-ip>` for either EC2 instance and you should see the Nginx welcome page.
