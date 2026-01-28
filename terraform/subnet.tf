# ============================================================================
# Subnet for ZDM Service Host
# ============================================================================
# Creates a subnet within the existing VNet for the ZDM VM
# Uses native azurerm resource (no AVM module available for subnets)
# ============================================================================

resource "azurerm_subnet" "zdm" {
  name                 = var.subnet_name
  resource_group_name  = data.azurerm_resource_group.zdm.name
  virtual_network_name = data.azurerm_virtual_network.zdm.name
  address_prefixes     = [local.subnet_address_prefix]
}
