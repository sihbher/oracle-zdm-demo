# ============================================================================
# Public IP Address for ZDM VM
# ============================================================================
# Creates a static public IP for SSH access to the ZDM Service Host
# Uses native azurerm resource for simplicity
# ============================================================================

resource "azurerm_public_ip" "zdm" {
  name                = "${var.vm_name}-pip"
  location            = data.azurerm_resource_group.zdm.location
  resource_group_name = data.azurerm_resource_group.zdm.name

  allocation_method = "Static"
  sku               = "Standard"

  tags = local.common_tags
}
