#!/bin/bash
# Kubernetes the Hard Way - Quick Setup Script
# Region: us-east-2

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🚀 Kubernetes the Hard Way - EC2 Setup${NC}"
echo "=================================================="

# Check prerequisites
echo -e "${YELLOW}📋 Checking prerequisites...${NC}"

# Check if AWS CLI is installed
if ! command -v aws &> /dev/null; then
    echo -e "${RED}❌ AWS CLI not found. Please install it first:${NC}"
    echo "   curl 'https://awscli.amazonaws.com/AWSCLIV2.pkg' -o 'AWSCLIV2.pkg'"
    echo "   sudo installer -pkg AWSCLIV2.pkg -target /"
    exit 1
fi

# Check if Terraform is installed
if ! command -v terraform &> /dev/null; then
    echo -e "${YELLOW}⚠️  Terraform not found. Installing via Homebrew...${NC}"
    if command -v brew &> /dev/null; then
        brew tap hashicorp/tap
        brew install hashicorp/tap/terraform
    else
        echo -e "${RED}❌ Please install Terraform manually:${NC}"
        echo "   https://developer.hashicorp.com/terraform/downloads"
        exit 1
    fi
fi

# Check AWS credentials
echo -e "${YELLOW}🔐 Checking AWS credentials...${NC}"
if ! aws sts get-caller-identity &> /dev/null; then
    echo -e "${RED}❌ AWS credentials not configured. Run:${NC}"
    echo "   aws configure"
    exit 1
fi

# Get current AWS region
CURRENT_REGION=$(aws configure get region)
if [ "$CURRENT_REGION" != "us-east-2" ]; then
    echo -e "${YELLOW}⚠️  Current AWS region is $CURRENT_REGION. Setting to us-east-2...${NC}"
    aws configure set region us-east-2
fi

echo -e "${GREEN}✅ Prerequisites check passed!${NC}"

# Get user's public IP
echo -e "${YELLOW}🌐 Getting your public IP address...${NC}"
MY_IP=$(curl -s https://ipinfo.io/ip)
echo -e "${GREEN}📍 Your IP: $MY_IP${NC}"

# Create SSH key pair if it doesn't exist
KEY_NAME="k8s-hard-way-key"
echo -e "${YELLOW}🔑 Setting up SSH key pair...${NC}"

if ! aws ec2 describe-key-pairs --key-names $KEY_NAME &> /dev/null; then
    echo -e "${YELLOW}🔑 Creating new SSH key pair: $KEY_NAME${NC}"
    aws ec2 create-key-pair \
        --key-name $KEY_NAME \
        --query 'KeyMaterial' \
        --output text > ~/.ssh/${KEY_NAME}.pem
    chmod 400 ~/.ssh/${KEY_NAME}.pem
    echo -e "${GREEN}✅ SSH key created: ~/.ssh/${KEY_NAME}.pem${NC}"
else
    echo -e "${GREEN}✅ SSH key pair already exists${NC}"
fi

# Create terraform.tfvars file
echo -e "${YELLOW}📝 Creating Terraform variables file...${NC}"
cat > terraform.tfvars <<EOF
# Kubernetes the Hard Way - Variables
key_name = "$KEY_NAME"
my_ip = "$MY_IP"
use_spot_instances = true  # Set to false for on-demand instances
EOF

echo -e "${GREEN}✅ terraform.tfvars created${NC}"

# Initialize and apply Terraform
echo -e "${YELLOW}🏗️  Initializing Terraform...${NC}"
terraform init

echo -e "${YELLOW}📋 Planning infrastructure...${NC}"
terraform plan

echo -e "${BLUE}🚀 Ready to deploy! Do you want to proceed? (y/n)${NC}"
read -r response
if [[ "$response" =~ ^([yY][eE][sS]|[yY])$ ]]; then
    echo -e "${YELLOW}🚀 Deploying infrastructure...${NC}"
    terraform apply -auto-approve
    
    echo -e "${GREEN}🎉 Infrastructure deployed successfully!${NC}"
    echo ""
    echo -e "${BLUE}📝 Next Steps:${NC}"
    echo "1. Add the SSH config to your ~/.ssh/config file (shown in output above)"
    echo "2. Test SSH access: ssh controller"
    echo "3. Start the Kubernetes the Hard Way tutorial!"
    echo ""
    echo -e "${YELLOW}💡 Useful commands:${NC}"
    echo "- terraform output              # Show all outputs"
    echo "- terraform output ssh_config   # Show SSH configuration"
    echo "- terraform destroy             # Clean up when done"
    echo ""
    echo -e "${YELLOW}💰 Cost Management:${NC}"
    echo "- aws ec2 stop-instances --instance-ids \$(terraform output -json | jq -r '.controller_instance_id.value, .worker_instance_ids.value[], .loadbalancer_instance_id.value')  # Stop instances"
    echo "- aws ec2 start-instances --instance-ids \$(terraform output -json | jq -r '.controller_instance_id.value, .worker_instance_ids.value[], .loadbalancer_instance_id.value') # Start instances"
    
else
    echo -e "${YELLOW}⏸️  Deployment cancelled. You can run 'terraform apply' later.${NC}"
fi

echo ""
echo -e "${GREEN}🚀 Setup complete! Happy learning!${NC}"
