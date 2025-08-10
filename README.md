# Kubernetes the Hard Way - AWS EC2 Edition

🚀 **Automated AWS EC2 infrastructure for [Kubernetes the Hard Way](https://github.com/kelseyhightower/kubernetes-the-hard-way) tutorial**

This project provides a complete, cost-optimized AWS EC2 setup for learning Kubernetes internals through Kelsey Hightower's famous "Kubernetes the Hard Way" tutorial. Perfect for DevOps engineers, SREs, and developers who want to understand Kubernetes from the ground up.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![AWS](https://img.shields.io/badge/AWS-EC2-orange.svg)](https://aws.amazon.com/ec2/)
[![Terraform](https://img.shields.io/badge/Terraform-1.0+-blue.svg)](https://www.terraform.io/)

## 🎯 Why This Setup?

- **💰 Cost-optimized**: Spot instances (60-70% savings), only ~$4-8 total cost
- **⚡ Fast deployment**: 5-minute automated setup vs hours of manual configuration  
- **🏗️ Production-like**: Real AWS networking, not just local VMs
- **🛡️ Secure**: Proper VPC, security groups, encrypted storage
- **🎓 Learning-focused**: Clear architecture with educational value

## 📋 Prerequisites

- AWS CLI installed and configured
- Terraform >= 1.0
- An AWS account with appropriate permissions
- macOS, Linux, or WSL

## 🚀 Quick Start

1. **Clone this repository**
   ```bash
   git clone https://github.com/YOUR_USERNAME/k8s-hard-way-aws.git
   cd k8s-hard-way-aws
   ```

2. **Run the automated setup**
   ```bash
   chmod +x setup.sh
   ./setup.sh
   ```

3. **Connect to your cluster**
   ```bash
   ssh controller
   ssh worker-0
   ssh worker-1
   ssh loadbalancer
   ```

4. **Start the tutorial**
   Follow the [official Kubernetes the Hard Way guide](https://github.com/kelseyhightower/kubernetes-the-hard-way) using your new infrastructure!

## 🏗️ Infrastructure Overview

```
┌─────────────────┐    ┌─────────────────┐
│   Load Balancer │    │   Controller    │
│   10.240.0.30   │───▶│   10.240.0.10   │
│   (HAProxy)     │    │ (Control Plane) │
└─────────────────┘    └─────────────────┘
                                │
                       ┌────────┴────────┐
                       │                 │
                ┌─────────────┐   ┌─────────────┐
                │  Worker-0   │   │  Worker-1   │
                │ 10.240.0.20 │   │ 10.240.0.21 │
                └─────────────┘   └─────────────┘
```

**Instance Details:**
- **Controller**: t4g.small (ARM64) - Kubernetes control plane
- **Workers**: 2x t4g.small (ARM64) - Kubernetes worker nodes  
- **Load Balancer**: t4g.small (ARM64) - HAProxy for API access
- **Network**: VPC with public subnet in us-east-2
- **Storage**: Encrypted GP3 EBS volumes

## 🛠️ Manual Setup (Alternative)

If you prefer manual control:

1. **Configure variables**
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars with your preferences
   ```

2. **Deploy infrastructure**
   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

3. **Get connection info**
   ```bash
   terraform output ssh_config
   ```

## 📚 What You'll Learn

By completing this tutorial, you'll gain deep understanding of:

### Core Kubernetes Components
- **etcd**: Distributed key-value store and cluster state
- **API Server**: Central management entity and authentication
- **Controller Manager**: Core control loops
- **Scheduler**: Pod placement decisions
- **kubelet**: Node agent and container lifecycle
- **kube-proxy**: Network rules and service discovery

### Security & Networking
- **PKI & Certificates**: Mutual TLS between components
- **RBAC**: Role-based access control
- **Network Policies**: Pod-to-pod communication
- **CNI Plugins**: Container network interface
- **Service Discovery**: DNS and service routing

### Operational Skills
- **Cluster Bootstrapping**: Manual component setup
- **Troubleshooting**: Debug techniques for each component
- **Monitoring**: Health checks and logging
- **Backup & Recovery**: etcd backup strategies

## 🔧 Customization

### Different AWS Regions
```bash
# Edit terraform.tfvars
aws_region = "us-west-2"  # Change from us-east-2
```

### Instance Types
```bash
# Edit terraform.tfvars  
instance_type = "t3.small"     # Use x86_64 instead of ARM64
use_spot_instances = false     # Use on-demand for reliability
```

### Network Configuration
```bash
# Edit main.tf for custom CIDR blocks
cidr_block = "10.240.0.0/16"  # Main VPC
subnet_cidr = "10.240.0.0/24" # Subnet for instances
```

## 🧹 Cleanup

**⚠️ Important**: Always clean up to avoid unexpected charges!

```bash
# Destroy all infrastructure
terraform destroy

# Verify cleanup
aws ec2 describe-instances --filters "Name=tag:Project,Values=kubernetes-hard-way"
```

## 🤝 Contributing

We welcome contributions! Please see our [Contributing Guide](CONTRIBUTING.md) for details.

### Areas for Improvement
- [ ] Support for multiple AWS regions
- [ ] Ansible playbooks for component installation
- [ ] Monitoring stack integration (Prometheus/Grafana)
- [ ] CI/CD pipeline examples
- [ ] Alternative CNI plugin configurations
- [ ] High availability setup for control plane

## 📖 Learning Resources

- [Official Kubernetes the Hard Way](https://github.com/kelseyhightower/kubernetes-the-hard-way)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [CNCF Curriculum](https://github.com/cncf/curriculum)
- [CKA Exam Prep](https://www.cncf.io/certification/cka/)

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- [Kelsey Hightower](https://github.com/kelseyhightower) for the original Kubernetes the Hard Way tutorial
- The Kubernetes community for excellent documentation
- Contributors who help improve this setup

## ⭐ Show Your Support

If this project helped you learn Kubernetes, please consider:
- Giving it a ⭐ on GitHub
- Sharing it with your team
- Contributing improvements
- Writing about your learning experience

---

**Happy Learning!** 🚀 Ready to become a Kubernetes expert?