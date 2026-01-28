# Quick Start Guide - ZDM Service Host Deployment

## Prerequisites

### 1. Existing Resources Required
```bash
# Verify Resource Group exists
az group show --name rg-zdm-migration

# Verify VNet exists
az network vnet show --resource-group rg-zdm-migration --name vnet-zdm
```

If they don't exist, create them:
```bash
# Create Resource Group
az group create --name rg-zdm-migration --location eastus

# Create Virtual Network
az network vnet create \
  --resource-group rg-zdm-migration \
  --name vnet-zdm \
  --address-prefix 10.2.0.0/16 \
  --location eastus
```

### 2. SSH Key
```bash
# Generate SSH key if it doesn't exist
ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa

# Verify public key exists
cat ~/.ssh/id_rsa.pub
```

## Deployment Steps

### 1. Configure Variables
```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
nano terraform.tfvars  # Edit with your values
```

**Critical variables to update:**
- `resource_group_name` - Must match existing RG
- `vnet_name` - Must match existing VNet
- `allowed_ssh_sources` - Your IP address for security

### 2. Initialize Terraform
```bash
terraform init
```

### 3. Review Plan
```bash
terraform plan
```

Expected resources to be created:
- 1 subnet
- 1 network security group
- 3 security rules
- 1 public IP
- 1 network interface
- 1 NSG association
- 1 managed disk
- 1 Linux VM
- 1 disk attachment
- 1 VM extension (if `enable_auto_setup = true`)

### 4. Deploy
```bash
terraform apply
```

Type `yes` when prompted.

## Post-Deployment

### 1. Get Connection Info
```bash
# Get SSH command
terraform output ssh_connection_command

# Or manually
ssh zdmadmin@$(terraform output -raw zdm_vm_public_ip)
```

### 2. Verify Setup
```bash
# Connect to VM
ssh zdmadmin@<public-ip>

# Verify data disk is mounted
df -h | grep /u01

# Check directory structure
ls -la /u01/

# Check setup logs
sudo cat /var/log/zdm-setup.log
```

### 3. Install ZDM
```bash
# 1. Download ZDM from Oracle website
# https://www.oracle.com/database/technologies/rac/zdm-downloads.html

# 2. Upload to VM
scp zdm*.zip zdmadmin@<public-ip>:/u01/software/

# 3. SSH to VM and install
ssh zdmadmin@<public-ip>
cd /u01/software
unzip zdm*.zip -d /u01/zdm
cd /u01/zdm
./zdminstall.sh setup oraclehome=/u01/zdm/base
```

## Troubleshooting

### VM Extension Failed
```bash
# SSH to VM
ssh zdmadmin@<public-ip>

# Check extension logs
sudo cat /var/log/zdm-setup.log
sudo cat /var/log/waagent.log | grep -i custom

# Manually mount disk if needed
sudo mount /dev/sdc1 /u01
```

### Can't Connect via SSH
```bash
# Verify NSG rules
az network nsg rule list \
  --resource-group rg-zdm-migration \
  --nsg-name vm-zdm-host-nsg \
  --output table

# Check public IP
az network public-ip show \
  --resource-group rg-zdm-migration \
  --name vm-zdm-host-pip \
  --query "{address: ipAddress, status: provisioningState}"
```

### Terraform Errors

**"Resource already exists"**
```bash
# Import existing resource or change names in terraform.tfvars
terraform import azurerm_subnet.zdm /subscriptions/.../subnets/...
```

**"Network not found"**
```bash
# Verify VNet name and resource group are correct
az network vnet list --resource-group rg-zdm-migration -o table
```

## Clean Up

### Destroy Resources
```bash
terraform destroy
```

**Note:** This will NOT delete:
- Resource Group (referenced via data source)
- Virtual Network (referenced via data source)

### Manual Cleanup
```bash
# If needed, delete RG and VNet manually
az network vnet delete --resource-group rg-zdm-migration --name vnet-zdm
az group delete --name rg-zdm-migration
```

## File Structure Reference

```
terraform/
├── versions.tf          # Terraform and provider config
├── data.tf              # References to existing resources
├── main.tf              # Main configuration
├── variables.tf         # Variable definitions
├── terraform.tfvars     # YOUR values (not in git)
├── subnet.tf            # Creates subnet in existing VNet
├── nsg.tf               # Network security group
├── public-ip.tf         # Public IP address
├── vm.tf                # VM, NIC, and data disk
├── vm-extension.tf      # Automated setup script
├── outputs.tf           # Deployment outputs
└── scripts/
    └── zdm-setup.sh     # VM configuration script
```

## Quick Commands Reference

```bash
# Format code
terraform fmt -recursive

# Validate configuration
terraform validate

# Plan changes
terraform plan

# Apply changes
terraform apply

# View specific output
terraform output zdm_vm_public_ip

# SSH to VM
terraform output -raw ssh_connection_command | bash

# Show all outputs
terraform output

# Destroy all resources
terraform destroy
```

## Security Checklist

For **Production** deployments:

- [ ] Update `allowed_ssh_sources` to specific IP ranges
- [ ] Review and adjust NSG rules
- [ ] Enable Azure Disk Encryption
- [ ] Use Azure Key Vault for secrets
- [ ] Enable Azure Monitor for VM
- [ ] Configure backup policies
- [ ] Implement Just-In-Time (JIT) VM access
- [ ] Consider removing Public IP and using Bastion
- [ ] Enable Azure Security Center recommendations
- [ ] Review and apply compliance policies

## Next Steps

1. ✅ Deploy infrastructure
2. ✅ Verify VM access
3. ⬜ Download and install ZDM software
4. ⬜ Configure network connectivity to source databases
5. ⬜ Set up VNet peering or VPN to on-premises
6. ⬜ Configure connectivity to Oracle Database@Azure
7. ⬜ Test ZDM evaluation phase
8. ⬜ Execute database migration

## Support & Documentation

- **Project README**: `README.md`
- **Deployment Summary**: `DEPLOYMENT_SUMMARY.md`
- **Oracle ZDM Docs**: https://docs.oracle.com/en/database/oracle/zero-downtime-migration/
- **Terraform Docs**: https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs
