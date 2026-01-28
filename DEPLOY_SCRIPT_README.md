# Deploy ZDM Script

Automated deployment of Oracle ZDM Service Host using Terraform + Ansible.

## Quick Start

```bash
# 1. Configure
cp .env.example .env
nano .env  # Add your Azure values

# 2. Deploy
./deploy-zdm.sh
```

## Commands

```bash
./deploy-zdm.sh              # Full deployment (default: fresh mode)
./deploy-zdm.sh --help       # Show detailed help
./deploy-zdm.sh --validate   # Validate prerequisites
```

## Features

- ✅ Auto-loads variables from `.env`
- ✅ Validates Azure CLI, Terraform, resources
- ✅ Handles three deployment modes (fresh, ansible-only, terraform-only)
- ✅ Granular execution control (--from-step, --tags, --skip-tags)
- ✅ Clear error messages with color output
- ✅ User confirmation for destructive changes

## Prerequisites

1. **Azure**: Existing Resource Group and VNet
2. **Tools**: Azure CLI (logged in), Terraform >= 1.5.0, Ansible >= 2.15
3. **SSH**: RSA key pair at path specified in .env

## Configuration (.env)

```bash
# Azure
ARM_SUBSCRIPTION_ID="your-subscription-id"
AZ_RESOURCE_GROUP="your-rg"
AZ_VNET_NAME="your-vnet"
AZ_LOCATION="eastus"

# Network (auto-detected if not set)
SUBNET_ADDRESS_PREFIX="10.2.1.0/24"
ALLOWED_SSH_SOURCES='["YOUR_IP/32"]'

# VM
VM_SIZE="Standard_D4s_v3"
SSH_USER="zdmadmin"
SSH_PUBLIC_KEY_FILE="~/.ssh/id_rsa.pub"
SSH_PRIVATE_KEY_FILE="~/.ssh/id_rsa"

# ZDM Azure Storage (for auto-download)
ZDM_SOFTWARE_RG="your-rg"
ZDM_STORAGE_ACCOUNT="yourstorageaccount"
ZDM_STORAGE_CONTAINER="zdm"
ZDM_FILENAME="V1051437-01.zip"
ZDM_USER_ASSIGNED_IDENTITY="id-zdm-storage"
```

## Granular Control

```bash
# Deployment modes
DEPLOYMENT_MODE=fresh ./deploy-zdm.sh        # Full deployment
DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh # Reconfigure VM only
DEPLOYMENT_MODE=terraform-only ./deploy-zdm.sh # Infrastructure only

# Step control
./deploy-zdm.sh --from-step step4            # Start from specific step
./deploy-zdm.sh --tags step4,step5           # Run specific steps
./deploy-zdm.sh --skip-tags step1,step2      # Skip specific steps
```

**Steps:** step1 (users), step2 (packages), step3 (network), step4 (swap/disk), step5 (ZDM)

## Validation

```bash
./deploy-zdm.sh --validate
```

Checks:
- Azure CLI installed and authenticated
- Terraform installed
- Resource Group and VNet exist
- SSH key exists and is RSA format
- Terraform configuration valid

## Troubleshooting

```bash
# Not logged in to Azure
az login

# Missing resources
az group create --name <rg> --location eastus
az network vnet create --resource-group <rg> --name <vnet> --address-prefix 10.2.0.0/16

# Missing SSH key
ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa
```

See `./deploy-zdm.sh --help` for complete documentation.
