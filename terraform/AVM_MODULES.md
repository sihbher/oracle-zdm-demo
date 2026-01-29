# ============================================================================
# Azure Verified Modules (AVM) Version Tracking
# ============================================================================
# This file documents the Azure Verified Modules used in this deployment
# and their respective versions for reproducibility and compliance
# ============================================================================

## Modules Used

### 1. Network Security Group (NSG)
- **Module**: `Azure/avm-res-network-networksecuritygroup/azurerm`
- **File**: `terraform/nsg.tf`
- **Version**: `0.5.1`
- **Purpose**: Manages security rules for SSH and Oracle Database communication
- **Security Rules**:
  - AllowSSH (Priority 100): SSH access from authorized sources
  - AllowOracleInbound (Priority 110): Oracle DB ports 1521-1522
  - AllowOutbound (Priority 100): Outbound internet access
- **Configuration**: Each rule includes explicit `name` attribute as required by module
- **NSG Association**: Attached to VM primary network interface via `azurerm_network_interface_security_group_association`
- **Reference**: https://github.com/Azure/terraform-azurerm-avm-res-network-networksecuritygroup

### 2. Linux Virtual Machine
- **Module**: `Azure/avm-res-compute-virtualmachine/azurerm`
- **File**: `terraform/vm.tf`
- **Version**: `0.20.0`
- **Purpose**: Deploys Oracle Linux VM for ZDM Service Host
- **Key Features**:
  - **VM Size**: Configured via `sku_size` parameter (not `vm_size`)
  - **OS Type**: Linux (configurable via `os_type` variable)
  - **Network Interface**: 
    - Primary NIC with dynamic private IP
    - Public IP association
    - Subnet via `private_ip_subnet_resource_id`
  - **Storage**:
    - OS Disk: Premium_LRS with ReadWrite caching
    - Data Disk: Managed disk via `data_disk_managed_disks` (not `data_disks`)
  - **Authentication**: SSH keys via `account_credentials.admin_credentials.ssh_keys` (list format)
  - **Managed Identities**:
    - System-assigned identity: Enabled
    - User-assigned identity: Optional, for Azure Storage access
  - **Auto-Shutdown**: Configured via `shutdown_schedules` with notification settings
  - **Availability Zone**: Random selection (1-3) or user-specified via variable
- **Reference**: https://github.com/Azure/terraform-azurerm-avm-res-compute-virtualmachine

### 3. Public IP Address
- **Module**: `Azure/avm-res-network-publicipaddress/azurerm`
- **File**: `terraform/public-ip.tf`
- **Version**: `~> 0.4`
- **Purpose**: Creates static public IP for SSH access
- **Configuration**: Standard SKU, Static allocation
- **Reference**: https://github.com/Azure/terraform-azurerm-avm-res-network-publicipaddress

## Key Implementation Details

### Module Parameter Corrections
Based on AVM module requirements, the following corrections were implemented:

1. **VM Module**:
   - ✅ `sku_size` instead of `vm_size`
   - ✅ `data_disk_managed_disks` instead of `data_disks`
   - ✅ `managed_identities` object with `system_assigned` and `user_assigned_resource_ids`
   - ✅ `account_credentials` with `admin_credentials.ssh_keys` as list
   - ✅ `private_ip_subnet_resource_id` in network interface configuration
   - ✅ `shutdown_schedules` map for auto-shutdown configuration
   - ✅ `os_type` variable for operating system specification

2. **NSG Module**:
   - ✅ Each security rule requires explicit `name` attribute
   - ✅ Network interface association uses `module.vm.network_interfaces["primary"].id`

3. **Outputs**:
   - ✅ `module.vm.name` instead of `virtual_machine_name`
   - ✅ `module.vm.resource_id` instead of `virtual_machine_id`
   - ✅ `module.vm.virtual_machine_azurerm.private_ip_address` for private IP
   - ✅ `module.vm.network_interfaces["primary"].id` for NIC ID access

## Benefits of AVM

✅ **Microsoft-Tested**: All modules are tested and maintained by Microsoft  
✅ **Security**: Built-in security best practices and configurations  
✅ **Compliance**: Aligned with Cloud Adoption Framework and Azure policies  
✅ **Consistency**: Standard interfaces and patterns across modules  
✅ **Maintainability**: Regular updates and security patches  
✅ **Documentation**: Comprehensive inline code documentation  
✅ **Best Practices**: Follows official examples and patterns from AVM repository

## References

- **Azure Verified Modules Catalog**: https://azure.github.io/Azure-Verified-Modules/
- **Terraform AVM Module Index**: https://azure.github.io/Azure-Verified-Modules/indexes/terraform/tf-resource-modules/
- **AVM Specifications**: https://github.com/Azure/Azure-Verified-Modules
- **Example Implementations**: 
  - [Linux VM with SSH Auth](https://github.com/Azure/terraform-azurerm-avm-res-compute-virtualmachine/tree/main/examples/linux_ubuntu_w_ssh_auth)
  - [NSG with Rules](https://github.com/Azure/terraform-azurerm-avm-res-network-networksecuritygroup/tree/main/examples/example_with_NSG_rule)

---
**Last Updated**: 2026-01-29  
**Terraform Version**: >= 1.10.0  
**Azure Provider Version**: ~> 4.0  
**Random Provider Version**: ~> 3.0
