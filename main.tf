# Kubernetes the Hard Way - EC2 Infrastructure
# Region: us-east-2 (Ohio)
# Optimized for cost and learning

terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-2"
}

# Variables
variable "key_name" {
  description = "AWS Key Pair name for SSH access"
  type        = string
  default     = "k8s-hard-way-key"
}

variable "my_ip" {
  description = "Your public IP address for SSH access"
  type        = string
  # Get your IP: curl -s https://ipinfo.io/ip
}

variable "use_spot_instances" {
  description = "Use spot instances for cost savings (60-70% cheaper)"
  type        = bool
  default     = true
}

# Data sources
data "aws_availability_zones" "available" {
  state = "available"
}

# Get latest Debian 12 AMI (ARM64 for better cost efficiency)
data "aws_ami" "debian12" {
  most_recent = true
  owners      = ["136693071363"] # Debian official

  filter {
    name   = "name"
    values = ["debian-12-arm64-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# VPC and Networking
resource "aws_vpc" "k8s_vpc" {
  cidr_block           = "10.240.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name        = "k8s-hard-way-vpc"
    Environment = "learning"
    Project     = "kubernetes-hard-way"
  }
}

resource "aws_internet_gateway" "k8s_igw" {
  vpc_id = aws_vpc.k8s_vpc.id

  tags = {
    Name    = "k8s-hard-way-igw"
    Project = "kubernetes-hard-way"
  }
}

resource "aws_subnet" "k8s_subnet" {
  vpc_id                  = aws_vpc.k8s_vpc.id
  cidr_block              = "10.240.0.0/24"
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name    = "k8s-hard-way-subnet"
    Project = "kubernetes-hard-way"
  }
}

resource "aws_route_table" "k8s_rt" {
  vpc_id = aws_vpc.k8s_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.k8s_igw.id
  }

  tags = {
    Name    = "k8s-hard-way-rt"
    Project = "kubernetes-hard-way"
  }
}

resource "aws_route_table_association" "k8s_rta" {
  subnet_id      = aws_subnet.k8s_subnet.id
  route_table_id = aws_route_table.k8s_rt.id
}

# Security Group
resource "aws_security_group" "k8s_sg" {
  name_prefix = "k8s-hard-way-"
  vpc_id      = aws_vpc.k8s_vpc.id

  # SSH access from your IP
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["${var.my_ip}/32"]
    description = "SSH access from your IP"
  }

  # Kubernetes API Server
  ingress {
    from_port   = 6443
    to_port     = 6443
    protocol    = "tcp"
    cidr_blocks = ["${var.my_ip}/32"]
    description = "Kubernetes API Server"
  }

  # Internal cluster communication
  ingress {
    from_port = 0
    to_port   = 65535
    protocol  = "tcp"
    self      = true
    description = "Internal cluster communication"
  }

  ingress {
    from_port = 0
    to_port   = 65535
    protocol  = "udp"
    self      = true
    description = "Internal cluster communication UDP"
  }

  # ICMP for ping
  ingress {
    from_port = -1
    to_port   = -1
    protocol  = "icmp"
    self      = true
    description = "ICMP for internal communication"
  }

  # All outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "All outbound traffic"
  }

  tags = {
    Name    = "k8s-hard-way-sg"
    Project = "kubernetes-hard-way"
  }
}

# Launch Template for consistent configuration
resource "aws_launch_template" "k8s_template" {
  name_prefix   = "k8s-hard-way-"
  image_id      = data.aws_ami.debian12.id
  instance_type = "t4g.small"  # ARM64, cost-effective
  key_name      = var.key_name

  # Security groups configured in network interface instead
  network_interfaces {
    associate_public_ip_address = true
    security_groups             = [aws_security_group.k8s_sg.id]
    device_index                = 0
  }

  # Instance market options for spot instances
  dynamic "instance_market_options" {
    for_each = var.use_spot_instances ? [1] : []
    content {
      market_type = "spot"
      spot_options {
        spot_instance_type = "one-time"
      }
    }
  }

  user_data = base64encode(<<-EOF
#!/bin/bash
apt-get update
apt-get install -y curl wget tmux htop

# Set up hostname resolution
echo "127.0.0.1 $(hostname)" >> /etc/hosts

# Install useful tools for the tutorial
apt-get install -y jq openssl

# Create kubernetes user
useradd -m -s /bin/bash kubernetes
mkdir -p /home/kubernetes/.ssh
cp /home/admin/.ssh/authorized_keys /home/kubernetes/.ssh/
chown -R kubernetes:kubernetes /home/kubernetes/.ssh
echo "kubernetes ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers
EOF
  )

  tag_specifications {
    resource_type = "instance"
    tags = {
      Project = "kubernetes-hard-way"
    }
  }
}

# Controller (Control Plane) Instance
resource "aws_instance" "controller" {
  launch_template {
    id      = aws_launch_template.k8s_template.id
    version = "$Latest"
  }

  subnet_id  = aws_subnet.k8s_subnet.id
  private_ip = "10.240.0.10"
  
  root_block_device {
    volume_size = 20
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Name = "controller"
    Role = "control-plane"
    Project = "kubernetes-hard-way"
  }
}

# Worker Instances
resource "aws_instance" "worker" {
  count = 2
  
  launch_template {
    id      = aws_launch_template.k8s_template.id
    version = "$Latest"
  }

  subnet_id  = aws_subnet.k8s_subnet.id
  private_ip = "10.240.0.2${count.index}"
  
  root_block_device {
    volume_size = 20
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Name = "worker-${count.index}"
    Role = "worker"
    Project = "kubernetes-hard-way"
  }
}

# Load Balancer Instance (HAProxy for API server)
resource "aws_instance" "loadbalancer" {
  launch_template {
    id      = aws_launch_template.k8s_template.id
    version = "$Latest"
  }

  subnet_id  = aws_subnet.k8s_subnet.id
  private_ip = "10.240.0.30"
  
  root_block_device {
    volume_size = 10
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Name = "loadbalancer"
    Role = "loadbalancer"
    Project = "kubernetes-hard-way"
  }
}

# Outputs
output "controller_public_ip" {
  value = aws_instance.controller.public_ip
  description = "Controller public IP"
}

output "controller_private_ip" {
  value = aws_instance.controller.private_ip
  description = "Controller private IP"
}

output "worker_public_ips" {
  value = aws_instance.worker[*].public_ip
  description = "Worker public IPs"
}

output "worker_private_ips" {
  value = aws_instance.worker[*].private_ip
  description = "Worker private IPs"
}

output "loadbalancer_public_ip" {
  value = aws_instance.loadbalancer.public_ip
  description = "Load balancer public IP"
}

output "loadbalancer_private_ip" {
  value = aws_instance.loadbalancer.private_ip
  description = "Load balancer private IP"
}

output "ssh_config" {
  value = <<-EOF

# Add this to your ~/.ssh/config file:
Host controller
    HostName ${aws_instance.controller.public_ip}
    User admin
    IdentityFile ~/.ssh/${var.key_name}.pem
    StrictHostKeyChecking no

Host worker-0
    HostName ${aws_instance.worker[0].public_ip}
    User admin
    IdentityFile ~/.ssh/${var.key_name}.pem
    StrictHostKeyChecking no

Host worker-1
    HostName ${aws_instance.worker[1].public_ip}
    User admin
    IdentityFile ~/.ssh/${var.key_name}.pem
    StrictHostKeyChecking no

Host loadbalancer
    HostName ${aws_instance.loadbalancer.public_ip}
    User admin
    IdentityFile ~/.ssh/${var.key_name}.pem
    StrictHostKeyChecking no

EOF
  description = "SSH configuration for easy access"
}

output "cost_estimate" {
  value = <<-EOF

💰 COST ESTIMATE (us-east-2):
${var.use_spot_instances ? "🔹 Spot Instances (60-70% savings):" : "🔹 On-Demand Instances:"}
- 4x t4g.small: ~$${var.use_spot_instances ? "0.15" : "0.50"}/hour
- EBS storage (70GB): ~$0.08/hour
- Data transfer: ~$0.02/hour
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Total: ~$${var.use_spot_instances ? "0.25" : "0.60"}/hour (${var.use_spot_instances ? "$6" : "$14.40"}/day)

⏱️  Expected tutorial time: 15-20 hours
💵 Total cost: $${var.use_spot_instances ? "4-5" : "9-12"}

💡 Pro tip: Stop instances when not working to save money!

EOF
  description = "Estimated costs for running the infrastructure"
}