# ============================================================================
# ZDM Service Host Virtual Machine
# ============================================================================
# Deploys Oracle Linux VM for ZDM Service Host
# Uses native azurerm resources for better control in incremental deployment
# ============================================================================

# Network Interface for ZDM VM
resource "azurerm_network_interface" "zdm" {
  name                = "${var.vm_name}-nic"
  location            = data.azurerm_resource_group.zdm.location
  resource_group_name = data.azurerm_resource_group.zdm.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.zdm.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.zdm.id
  }

  tags = local.common_tags
}

# Associate NSG with NIC
resource "azurerm_network_interface_security_group_association" "zdm" {
  network_interface_id      = azurerm_network_interface.zdm.id
  network_security_group_id = azurerm_network_security_group.zdm.id
}

# Managed Disk for ZDM logs and software
resource "azurerm_managed_disk" "zdm_data" {
  name                 = "${var.vm_name}-data-disk"
  location             = data.azurerm_resource_group.zdm.location
  resource_group_name  = data.azurerm_resource_group.zdm.name
  storage_account_type = var.data_disk_type
  create_option        = "Empty"
  disk_size_gb         = var.data_disk_size_gb

  tags = local.common_tags

  lifecycle {
    # Prevent disk deletion while attached to VM
    # The attachment must be destroyed first
    create_before_destroy = false
  }
}

# ZDM Service Host Linux VM
resource "azurerm_linux_virtual_machine" "zdm" {
  name                = var.vm_name
  location            = data.azurerm_resource_group.zdm.location
  resource_group_name = data.azurerm_resource_group.zdm.name
  size                = var.vm_size

  # Network configuration
  network_interface_ids = [
    azurerm_network_interface.zdm.id
  ]

  # Admin user configuration
  admin_username                  = var.admin_username
  disable_password_authentication = true

  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key != "" ? var.ssh_public_key : file("${var.ssh_private_key_file}.pub")
  }

  # Oracle Linux 8 from Azure Marketplace
  source_image_reference {
    publisher = var.oracle_linux_publisher
    offer     = var.oracle_linux_offer
    sku       = var.oracle_linux_sku
    version   = var.oracle_linux_version
  }

  # OS Disk configuration
  os_disk {
    name                 = "${var.vm_name}-os-disk"
    caching              = "ReadWrite"
    storage_account_type = var.os_disk_type
    disk_size_gb         = var.os_disk_size_gb
  }

  # Boot diagnostics
  boot_diagnostics {
    storage_account_uri = null # Uses managed storage account
  }

  # Managed Identity for binary downloads from Azure Storage
  dynamic "identity" {
    for_each = var.user_assigned_identity_id != "" ? [1] : []
    content {
      type = "UserAssigned"
      identity_ids = [
        var.user_assigned_identity_id
      ]
    }
  }

  tags = local.common_tags

  depends_on = [
    azurerm_network_interface_security_group_association.zdm
  ]
}

# Attach Data Disk to VM
resource "azurerm_virtual_machine_data_disk_attachment" "zdm_data" {
  managed_disk_id    = azurerm_managed_disk.zdm_data.id
  virtual_machine_id = azurerm_linux_virtual_machine.zdm.id
  lun                = 0
  caching            = "ReadWrite"

  depends_on = [
    azurerm_linux_virtual_machine.zdm
  ]
}

# ============================================================================
# Auto-Shutdown Schedule
# ============================================================================
# Configures automatic VM shutdown to save costs during non-working hours
# ============================================================================

resource "azurerm_dev_test_global_vm_shutdown_schedule" "zdm" {
  count              = var.enable_auto_shutdown ? 1 : 0
  virtual_machine_id = azurerm_linux_virtual_machine.zdm.id
  location           = data.azurerm_resource_group.zdm.location
  enabled            = true

  daily_recurrence_time = var.auto_shutdown_time
  timezone              = var.auto_shutdown_timezone

  notification_settings {
    enabled         = var.auto_shutdown_notification_enabled
    time_in_minutes = var.auto_shutdown_notification_minutes
    email           = var.auto_shutdown_notification_email != "" ? var.auto_shutdown_notification_email : null
  }

  tags = local.common_tags

  depends_on = [
    azurerm_linux_virtual_machine.zdm
  ]
}
