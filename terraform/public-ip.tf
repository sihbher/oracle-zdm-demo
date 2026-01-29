# ============================================================================
# Public IP Address - Azure Verified Module (AVM)
# ============================================================================
# Deploys static public IP for SSH access to ZDM Service Host using AVM
# Uses Azure Verified Module for consistent, tested configuration
#
# AVM Module: avm/res/network/public-ip-address
# Reference: https://github.com/Azure/terraform-azurerm-avm-res-network-publicipaddress
# ============================================================================

module "public_ip" {
  source = "Azure/avm-res-network-publicipaddress/azurerm"
  version = "0.2.1"

  # Naming and location
  name                = "${var.vm_name}-pip"
  resource_group_name = data.azurerm_resource_group.zdm.name
  location            = data.azurerm_resource_group.zdm.location

  # IP configuration
  allocation_method       = "Static"
  sku                    = "Standard"
  idle_timeout_in_minutes = 4

  # Tags
  tags = local.common_tags
}
