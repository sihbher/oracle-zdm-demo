# ============================================================================
# Linux Virtual Machine - Azure Verified Module (AVM)
# ============================================================================
# Deploys Oracle Linux VM for ZDM Service Host using AVM
# Uses Azure Verified Module for secure, tested, best-practice configuration
#
# AVM Module: avm/res/compute/virtual-machine
# Reference: https://github.com/Azure/terraform-azurerm-avm-res-compute-virtualmachine
# ============================================================================

module "vm" {
  source = "Azure/avm-res-compute-virtualmachine/azurerm"
  version = "0.20.0"

  # Core VM configuration
  name                = var.vm_name
  resource_group_name = data.azurerm_resource_group.zdm.name
  location            = data.azurerm_resource_group.zdm.location
  sku_size            = var.vm_size
  zone                = local.selected_zone  # Use selected zone (provided or random)

  # OS configuration - Oracle Linux 8
  source_image_reference = {
    publisher = var.oracle_linux_publisher
    offer     = var.oracle_linux_offer
    sku       = var.oracle_linux_sku
    version   = var.oracle_linux_version
  }

  # Network interface configuration
  network_interfaces = {
    primary = {
      name = "${var.vm_name}-nic"
      ip_configurations = {
        primary = {
          name                          = "internal"
          private_ip_address_allocation = "Dynamic"
          public_ip_address_resource_id = module.public_ip.resource_id
          private_ip_subnet_resource_id = azurerm_subnet.zdm.id
        }
      }
    }
  }

  # OS Disk configuration
  os_disk = {
    caching              = "ReadWrite"
    storage_account_type = var.os_disk_type
    disk_size_gb         = var.os_disk_size_gb
    name                 = "${var.vm_name}-os-disk"
  }

  # OS Type
  os_type = var.os_type

  # Account credentials with SSH authentication
  account_credentials = {
    admin_credentials = {
      username                           = var.admin_username
      ssh_keys                           = [var.ssh_public_key != "" ? var.ssh_public_key : file("${var.ssh_private_key_file}.pub")]
      generate_admin_password_or_ssh_key = false
    }
    password_authentication_disabled = true
  }

  # Data disk attachment
  data_disk_managed_disks = {
    zdm_data = {
      name                 = "${var.vm_name}-data-disk"
      storage_account_type = var.data_disk_type
      lun                  = 0
      caching              = "ReadWrite"
      disk_size_gb         = var.data_disk_size_gb
      create_option        = "Empty"
    }
  }

  # Managed Identity for binary downloads from Azure Storage and system operations
  managed_identities = {
    system_assigned            = true  # Enable system-assigned identity
    user_assigned_resource_ids = var.user_assigned_identity_id != "" ? [var.user_assigned_identity_id] : []
  }


  # Auto-shutdown schedule
  shutdown_schedules = var.enable_auto_shutdown ? {
    zdm_shutdown = {
      daily_recurrence_time = var.auto_shutdown_time
      timezone              = var.auto_shutdown_timezone
      enabled               = true
      notification_settings = {
        enabled         = var.auto_shutdown_notification_enabled
        email           = var.auto_shutdown_notification_email != "" ? var.auto_shutdown_notification_email : null
        time_in_minutes = tostring(var.auto_shutdown_notification_minutes)
        webhook_url     = null
      }
      tags = local.common_tags
    }
  } : {}

  # Tags
  tags = local.common_tags
  encryption_at_host_enabled = var.encryption_at_host_enabled

  depends_on = [
    azurerm_subnet.zdm,
    module.nsg,
    module.public_ip
  ]
}
