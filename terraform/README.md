# Oracle ZDM Service Host - Terraform Deployment

This deployment uses Azure Verified Modules (AVM) with a modular architecture following Azure and Terraform best practices.

## Architecture Overview

This deployment leverages **Azure Verified Modules (AVM)** - Microsoft-tested and maintained Terraform modules that ensure:
- ✅ Security best practices built-in
- ✅ Compliance with Cloud Adoption Framework
- ✅ Consistent interfaces and patterns
- ✅ Regular updates and security patches
- ✅ Comprehensive documentation

See [AVM_MODULES.md](AVM_MODULES.md) for detailed module version tracking and implementation details.

## File Structure

```
terraform/
├── providers.tf         # Terraform and provider configuration
├── data.tf              # Data sources for existing resources (RG, VNet, Subnets)
├── main.tf              # Main configuration and random zone selection
├── locals.tf            # Local values (tags, subnet calculation)
├── variables.tf         # Variable definitions
├── subnet.tf            # Subnet for ZDM VM
├── nsg.tf               # Network Security Group (AVM module)
├── public-ip.tf         # Public IP address (AVM module)
├── vm.tf                # Virtual Machine (AVM module)
├── jit_ssh_policy.tf    # Just-In-Time SSH access policy
├── outputs.tf           # Deployment outputs
├── terraform.tfvars.example  # Example variable values
├── AVM_MODULES.md       # AVM module version tracking
└── QUICKSTART.md        # Quick start deployment guide
```

## Deployment Approach

### Incremental Deployment

This code assumes the following resources **already exist**:
- **Resource Group**: Where all resources will be deployed
- **Virtual Network**: Virtual network that will contain the ZDM subnet

### Resources Created

1. **Subnet** (`subnet.tf`)
   - Dedicated subnet for ZDM VM
   - Created within existing VNet
   - Configurable address prefix

2. **Network Security Group** (`nsg.tf`) - **AVM Module**
   - Module: `Azure/avm-res-network-networksecuritygroup/azurerm` v0.5.1
   - Security rules with explicit names:
     - **AllowSSH** (Priority 100): SSH access from authorized IPs
     - **AllowOracleInbound** (Priority 110): Oracle DB ports 1521-1522 from VNet
     - **AllowOutbound** (Priority 100): All outbound traffic
   - Associated with VM primary network interface

3. **Public IP** (`public-ip.tf`) - **AVM Module**
   - Module: `Azure/avm-res-network-publicipaddress/azurerm` ~> 0.4
   - Static allocation, Standard SKU
   - Used for SSH access
   - Deployed in availability zones

4. **Virtual Machine** (`vm.tf`) - **AVM Module**
   - Module: `Azure/avm-res-compute-virtualmachine/azurerm` v0.20.0
   - **OS**: Oracle Linux 8 (configurable via `os_type` variable)
   - **VM Size**: Configured via `sku_size` parameter
   - **Network**: Primary NIC with dynamic private IP and public IP
   - **Storage**:
     - OS Disk: Premium SSD with ReadWrite caching
     - Data Disk: 128 GB Premium SSD (via `data_disk_managed_disks`)
   - **Authentication**: SSH key-based (via `account_credentials`)
   - **Managed Identities**:
     - System-assigned identity (always enabled)
     - User-assigned identity (optional, for Azure Storage access)
   - **Availability**: Random zone selection (1-3) or user-specified
   - **Auto-Shutdown**: Configurable schedule with email notifications

5. **JIT Access Policy** (`jit_ssh_policy.tf`)
   - Just-In-Time VM access for SSH (port 22)
   - Configurable duration (default: 3 hours)
   - Uses Azure Security Center / Defender for Cloud
   - Enhances security by limiting SSH access window

## Usage

### Prerequisites

1. **Existing Resources**:
   ```bash
   # Resource Group must exist
   az group show --name <resource-group-name>
   
   # VNet must exist
   az network vnet show --resource-group <rg-name> --name <vnet-name>
   ```

2. **SSH Key**:
   ```bash
   # Generate SSH key if it doesn't exist
   ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa
   ```

3. **Terraform Version**:
   - Terraform >= 1.10.0
   - Azure Provider (azurerm) ~> 4.0
   - Azure API Provider (azapi) ~> 2.0
   - Random Provider ~> 3.0
   - Curl Provider ~> 1.0

### Deployment Steps

1. **Initialize Terraform**:
   ```bash
   terraform init
   ```

2. **Create variables file** (based on `terraform.tfvars.example`):
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars with your values
   ```

3. **Review the Plan**:
   ```bash
   terraform plan
   ```

4. **Apply the Configuration**:
   ```bash
   terraform apply
   ```

### Important Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `resource_group_name` | Existing Resource Group name | `rg-zdm-service-host` |
| `vnet_name` | Existing VNet name | `vnet-zdm` |
| `subnet_address_prefix` | IP range for subnet | `10.2.1.0/24` |
| `vm_size` | VM size (SKU) | `Standard_D4s_v3` |
| `os_type` | Operating system type | `Linux` |
| `admin_username` | Administrator username | `zdmadmin` |
| `ssh_public_key` | SSH public key content | `""` (uses key file) |
| `ssh_private_key_file` | Path to SSH private key | `~/.ssh/id_rsa` |
| `allowed_ssh_sources` | IPs allowed for SSH | `["0.0.0.0/0"]` |
| `availability_zone` | Availability zone (1-3) | `null` (random) |
| `enable_auto_shutdown` | Enable VM auto-shutdown | `true` |
| `auto_shutdown_time` | Auto-shutdown time (HHMM) | `2200` |
| `jit_enabled` | Enable JIT access | `true` |

### AVM Module Configuration

The deployment uses Azure Verified Modules with specific configurations:

- **NSG Module**: Each security rule requires explicit `name` attribute
- **VM Module**: 
  - Uses `sku_size` parameter (not `vm_size`)
  - Data disks via `data_disk_managed_disks` 
  - Network subnet via `private_ip_subnet_resource_id`
  - SSH keys as list in `account_credentials`
  - Managed identities via `managed_identities` object

See [AVM_MODULES.md](AVM_MODULES.md) for complete module documentation.

## Post-Deployment

After successful deployment:

1. **Review Next Steps Output**:
   ```bash
   # View post-deployment instructions
   terraform output next_steps
   ```

2. **Connect to VM**:
   ```bash
   # Get the connection command
   terraform output ssh_connection_command
   
   # Or connect manually
   ssh zdmadmin@<public-ip>
   ```

3. **Verify Configuration**:
   ```bash
   # Check availability zone
   terraform output availability_zone
   
   # Check auto-shutdown schedule
   terraform output auto_shutdown_time
   
   # Verify JIT access status
   terraform output jit_enabled
   ```

4. **Download ZDM Software**:
   - Go to: https://www.oracle.com/database/technologies/rac/zdm-downloads.html
   - Download the latest version
   - Upload to the VM (location will be configured based on deployment)

5. **Install ZDM**:
   ```bash
   # Follow Oracle's installation guide
   # Installation paths and steps provided in next_steps output
   ```

## Security Considerations

### Development Environment
- SSH allowed from any IP (`0.0.0.0/0`)
- Public IP for easy access
- Auto-shutdown enabled to save costs

### Production Recommendations
1. **Network Security**:
   - Change `allowed_ssh_sources` to specific IPs or ranges
   - Consider using Azure Bastion instead of Public IP
   - Enable Network Watcher for monitoring

2. **Access Control**:
   - Enable JIT (Just-In-Time) VM access (included in deployment)
   - Use Azure AD integration for authentication
   - Implement MFA for SSH access

3. **Data Protection**:
   - Enable Azure Disk Encryption
   - Use Azure Backup for VM backups
   - Configure retention policies

4. **Secrets Management**:
   - Use Azure Key Vault for secrets
   - Store SSH keys in Key Vault
   - Rotate credentials regularly

5. **Compliance**:
   - Enable Azure Policy for governance
   - Configure diagnostic settings
   - Use Log Analytics for centralized logging

## Outputs

After deployment, the following outputs are available:

| Output | Description |
|--------|-------------|
| `vm_name` | Name of the ZDM VM |
| `vm_public_ip` | Public IP address |
| `admin_username` | Admin username for SSH |
| `zdm_vm_id` | Azure resource ID of the VM |
| `zdm_vm_name` | VM name (deprecated, use vm_name) |
| `zdm_vm_private_ip` | Private IP address |
| `zdm_vm_public_ip` | Public IP (deprecated, use vm_public_ip) |
| `ssh_connection_command` | SSH connection command |
| `jit_policy_name` | JIT access policy name (if enabled) |
| `jit_policy_id` | JIT access policy ID (if enabled) |
| `jit_enabled` | Whether JIT access is enabled |
| `jit_max_duration_hours` | Maximum JIT access duration |
| `resource_group_name` | Resource group name |
| `vnet_id` | Virtual network resource ID |
| `subnet_id` | Subnet resource ID |
| `auto_shutdown_enabled` | Whether auto-shutdown is enabled |
| `auto_shutdown_time` | Scheduled shutdown time with timezone |
| `availability_zone` | Availability zone where VM is deployed |
| `next_steps` | Post-deployment instructions |

## Troubleshooting

### VM Extension Failures
```bash
# View extension logs
ssh zdmadmin@<ip>
sudo cat /var/log/zdm-setup.log
```

### Data Disk Not Mounted
```bash
# Verify the disk
lsblk

# Mount manually if needed
sudo mount /dev/sdc1 /u01
```

### Terraform Errors

**"Resource already exists"**
- Verify resource names are not duplicated
- Check if resources from previous deployment still exist
- Review terraform state: `terraform state list`

**"Network not found"**
- Verify VNet exists and name is correct
- Ensure you're in the correct subscription: `az account show`
- Check resource group name matches existing RG

**"Subnet conflict"**
- Verify subnet range doesn't overlap with existing subnets
- Check VNet address space includes your subnet range
- Review existing subnets: `az network vnet subnet list`

**"Invalid value for input variable"**
- Check AVM module version compatibility
- Verify parameter names match module requirements
- See [AVM_MODULES.md](AVM_MODULES.md) for correct parameter names
- Review terraform.tfvars syntax

**AVM Module Errors**
- NSG rules require explicit `name` attribute
- VM module uses `sku_size` not `vm_size`
- Data disks use `data_disk_managed_disks` not `data_disks`
- Network interface subnet uses `private_ip_subnet_resource_id`
- SSH keys must be in list format in `account_credentials`
- OS type must be specified via `os_type` variable

### Common Issues

**Auto-Shutdown Not Working**
- Verify `enable_auto_shutdown = true` in tfvars
- Check notification email is valid (if enabled)
- Ensure timezone is correct for your region

**JIT Access Not Working**
- Verify JIT is enabled in tfvars
- Check Azure Security Center is configured
- Ensure proper RBAC permissions

**SSH Connection Refused**
- Verify NSG rules allow SSH from your IP
- Check if VM is running
- Verify public IP is assigned
- If using JIT, request access first

## Cleanup

To remove all deployed resources:

```bash
terraform destroy
```

**Note**: This will NOT delete the Resource Group or VNet (since they're referenced as existing resources via data sources).

To clean up specific resources:
```bash
# Remove specific resource
terraform destroy -target=module.vm

# Remove multiple resources
terraform destroy -target=module.vm -target=module.nsg
```

## Best Practices

### Cost Optimization
- ✅ Enable auto-shutdown for non-production environments
- ✅ Use appropriate VM sizes (don't over-provision)
- ✅ Consider Reserved Instances for production
- ✅ Use Azure Hybrid Benefit if applicable

### Performance
- ✅ Use Premium SSD for OS and data disks
- ✅ Enable accelerated networking (if VM size supports it)
- ✅ Place VM in appropriate availability zone
- ✅ Monitor disk and network metrics

### Reliability
- ✅ Deploy across availability zones (configured via variable)
- ✅ Configure Azure Backup
- ✅ Test disaster recovery procedures
- ✅ Monitor VM health and metrics

### Security
- ✅ Use JIT access for SSH (included)
- ✅ Restrict NSG rules to specific IPs
- ✅ Enable encryption at rest
- ✅ Use managed identities instead of credentials
- ✅ Regularly update OS and software

## Azure Verified Modules Benefits

This deployment leverages AVM modules which. For detailed information about the specific AVM modules used in this deployment, including version tracking and implementation details, see [AVM_MODULES.md](AVM_MODULES.md).


## References

### Documentation
- [Oracle ZDM Documentation](https://docs.oracle.com/en/database/oracle/zero-downtime-migration/)
- [Azure Verified Modules](https://azure.github.io/Azure-Verified-Modules/)
- [Terraform Azure Provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Azure VM Best Practices](https://learn.microsoft.com/en-us/azure/virtual-machines/linux/tutorial-manage-vm)

### AVM Module References
- [AVM VM Module](https://github.com/Azure/terraform-azurerm-avm-res-compute-virtualmachine)
- [AVM NSG Module](https://github.com/Azure/terraform-azurerm-avm-res-network-networksecuritygroup)
- [AVM Public IP Module](https://github.com/Azure/terraform-azurerm-avm-res-network-publicipaddress)

### Examples
- [Linux VM with SSH Auth](https://github.com/Azure/terraform-azurerm-avm-res-compute-virtualmachine/tree/main/examples/linux_ubuntu_w_ssh_auth)
- [NSG with Rules](https://github.com/Azure/terraform-azurerm-avm-res-network-networksecuritygroup/tree/main/examples/example_with_NSG_rule)

---

**Version**: 1.0.0  
**Last Updated**: 2026-01-29  
**Terraform Version**: >= 1.10.0  
**Azure Provider**: ~> 4.0  
**Azure API Provider**: ~> 2.0  
**Architecture**: Azure Verified Modules (AVM)
