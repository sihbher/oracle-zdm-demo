# 🚀 Quick Start

Deploy Oracle ZDM 21.5.2 Service Host on Azure in 5 minutes.

## Prerequisites

- Azure subscription with existing Resource Group and VNet
- Terraform ≥ 1.5.0, Ansible ≥ 2.15, Azure CLI (logged in)
- RSA SSH key pair
- Azure Storage Account with ZDM zip file (optional, for auto-download)

## Deploy

```bash
# 1. Configure
cp .env.example .env
nano .env  # Add Azure values

# 2. Deploy (3-5 min)
./deploy-zdm.sh

# 3. Validate
ssh zdmadmin@<VM_IP> "sudo su - zdmuser -c 'zdmcli query image'"
```

## Deployment Modes

```bash
# Full deployment
DEPLOYMENT_MODE=fresh ./deploy-zdm.sh

# Reconfigure existing VM
DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh

# Infrastructure only
DEPLOYMENT_MODE=terraform-only ./deploy-zdm.sh
```

## Advanced Control

```bash
# Start from specific step
./deploy-zdm.sh --from-step step4

# Run specific steps
./deploy-zdm.sh --tags step4,step5

# Skip steps
./deploy-zdm.sh --skip-tags step1,step2
```

**Steps:** `step1` (users), `step2` (packages), `step3` (network), `step4` (swap/disk), `step5` (ZDM)

See `./deploy-zdm.sh --help` for complete documentation.
# Edit .env
DEPLOYMENT_MODE=ansible-only

# Run Ansible only (reuses existing VM)
./deploy-zdm.sh
```

### Infrastructure only: `terraform-only`
```bash
# Edit .env
DEPLOYMENT_MODE=terraform-only

# Deploy VM without Ansible
./deploy-zdm.sh

# Run Ansible manually later
cd ansible
ansible-playbook playbook.yml
```

## Common Issues

### ❌ "Subscription not found"
```bash
az login
az account set --subscription <SUBSCRIPTION_ID>
```

### ❌ "SSH key must be RSA"
```bash
ssh-keygen -t rsa -b 4096 -f ~/.ssh/azure_key
# Update .env: SSH_PRIVATE_KEY_FILE=~/.ssh/azure_key
```

### ❌ "Resource Group not found"
```bash
az group create --name <RG_NAME> --location eastus
```

### ❌ "Virtual Network not found"
```bash
az network vnet create \
  --resource-group <RG_NAME> \
  --name <VNET_NAME> \
  --address-prefix 10.2.0.0/16
```

### ❌ "Ansible not installed"
```bash
pip3 install ansible
# Or: brew install ansible (macOS)
```

## What Gets Deployed

**Infrastructure** (via Terraform):
- Subnet (auto-calculated if not specified)
- NSG with SSH rule (auto-detects your IP)
- Public IP
- Network Interface
- VM: Oracle Linux 8, Standard_D4s_v3
- Disks: 64GB OS + 128GB data

**Configuration** (via Ansible):
- Data disk formatted and mounted at `/u02`
- System packages updated
- ZDM prerequisites installed
- Directory structure created
- Firewall configured
- SELinux set to permissive
- Oracle system limits applied
- Helper scripts created

## Next Steps

1. **Review deployment**: Check [README.md](README.md) for full documentation
2. **Ansible details**: See [ANSIBLE_DEPLOYMENT.md](ANSIBLE_DEPLOYMENT.md)
3. **Install ZDM**: Follow Oracle documentation
4. **Configure migration**: Set up source and target databases

## Cleanup

```bash
# Destroy all resources
./deploy-zdm.sh --destroy
```

**Note**: Resource Group and VNet are NOT deleted (they're data sources)

## Support

- **Terraform issues**: Check `terraform/` logs
- **Ansible issues**: Check playbook output, VM logs at `/var/log/zdm-ansible-setup.log`
- **VM access**: Verify NSG allows your IP
- **Oracle ZDM**: See [Oracle documentation](https://docs.oracle.com/en/database/oracle/zero-downtime-migration/)
