# ============================================================================
# Outputs for ZDM Service Host Deployment
# ============================================================================

# ----------------------------------------------------------------------------
# VM Information
# ----------------------------------------------------------------------------

output "vm_name" {
  description = "Name of the ZDM Service Host VM"
  value       = module.vm.name
}

output "vm_public_ip" {
  description = "Public IP address of the ZDM VM"
  value       = module.public_ip.public_ip_address
}

output "admin_username" {
  description = "Admin username for SSH access"
  value       = var.admin_username
}

output "zdm_vm_id" {
  description = "Resource ID of the ZDM Service Host VM"
  value       = module.vm.resource_id
}

output "zdm_vm_name" {
  description = "Name of the ZDM Service Host VM (deprecated, use vm_name)"
  value       = module.vm.name
}

output "zdm_vm_private_ip" {
  description = "Private IP address of the ZDM VM"
  value       = module.vm.virtual_machine_azurerm.private_ip_address
}

output "zdm_vm_public_ip" {
  description = "Public IP address of the ZDM VM (deprecated, use vm_public_ip)"
  value       = module.public_ip.public_ip_address
}

# ----------------------------------------------------------------------------
# SSH Connection Information
# ----------------------------------------------------------------------------

output "ssh_connection_command" {
  description = "SSH command to connect to ZDM VM"
  value       = "ssh -i ${var.ssh_private_key_file} ${var.admin_username}@${module.public_ip.public_ip_address}"
}

# ----------------------------------------------------------------------------
# JIT Policy Information
# ----------------------------------------------------------------------------

output "jit_policy_name" {
  description = "Name of the JIT access policy"
  value       = var.jit_enabled ? azapi_resource.jit_ssh_policy[0].name : null
}

output "jit_policy_id" {
  description = "ID of the JIT access policy"
  value       = var.jit_enabled ? azapi_resource.jit_ssh_policy[0].id : null
}

output "jit_enabled" {
  description = "Whether JIT access is enabled"
  value       = var.jit_enabled
}

output "jit_max_duration_hours" {
  description = "Maximum JIT access duration in hours"
  value       = var.jit_max_duration_hours
}

# ----------------------------------------------------------------------------
# Network Information
# ----------------------------------------------------------------------------

output "resource_group_name" {
  description = "Name of the resource group"
  value       = data.azurerm_resource_group.zdm.name
}

output "vnet_id" {
  description = "Resource ID of the virtual network"
  value       = data.azurerm_virtual_network.zdm.id
}

output "subnet_id" {
  description = "Resource ID of the ZDM subnet"
  value       = azurerm_subnet.zdm.id
}

# ----------------------------------------------------------------------------
# Next Steps
# ----------------------------------------------------------------------------

output "next_steps" {
  description = "Next steps after deployment"
  value       = <<-EOT
    
    ZDM Service Host deployed successfully!
    
    1. Connect to VM:
       ssh -i ${var.ssh_private_key_file} ${var.admin_username}@${module.public_ip.public_ip_address}
    
    2. Verify data disk is mounted:
       df -h | grep /u01
    
    3. Download ZDM software:
       https://www.oracle.com/database/technologies/rac/zdm-downloads.html
    
    4. Install ZDM:
       - Upload ZDM zip file to /u01/software
       - Extract and run installer
       - Configure ZDM for migration
    
    5. Review documentation:
       - README.md in this directory
       - Oracle ZDM documentation
    
  EOT
}

# ----------------------------------------------------------------------------
# Auto-Shutdown Configuration
# ----------------------------------------------------------------------------

output "auto_shutdown_enabled" {
  description = "Whether auto-shutdown is enabled"
  value       = var.enable_auto_shutdown
}

output "auto_shutdown_time" {
  description = "Scheduled auto-shutdown time (local timezone)"
  value       = var.enable_auto_shutdown ? "${substr(var.auto_shutdown_time, 0, 2)}:${substr(var.auto_shutdown_time, 2, 2)} ${var.auto_shutdown_timezone}" : "Not configured"
}

# ----------------------------------------------------------------------------
# Availability Zone Information
# ----------------------------------------------------------------------------

output "availability_zone" {
  description = "Availability zone where the VM is deployed"
  value       = local.selected_zone
}
