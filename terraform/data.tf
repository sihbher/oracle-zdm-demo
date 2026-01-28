# ============================================================================
# Data Sources - Existing Resources
# ============================================================================
# This file references existing Azure resources that are already deployed
# (incremental deployment approach)
# ============================================================================

# Reference to existing Resource Group
data "azurerm_resource_group" "zdm" {
  name = var.resource_group_name
}

# Reference to existing Virtual Network
data "azurerm_virtual_network" "zdm" {
  name                = var.vnet_name
  resource_group_name = var.resource_group_name
}

# Get all existing subnets in the VNet to avoid conflicts
data "azurerm_subnet" "existing" {
  for_each = toset(data.azurerm_virtual_network.zdm.subnets)

  name                 = each.value
  virtual_network_name = data.azurerm_virtual_network.zdm.name
  resource_group_name  = var.resource_group_name
}

# Fetch current public IP address of the executor (for automatic SSH source IP)
data "curl" "public_ip" {
  http_method = "GET"
  uri         = "https://api.ipify.org?format=json"
}

# Reference to existing User Assigned Managed Identity for binary downloads
data "azurerm_user_assigned_identity" "binary_download" {
  count               = var.user_assigned_identity_name != "" ? 1 : 0
  name                = var.user_assigned_identity_name
  resource_group_name = var.user_assigned_identity_rg != "" ? var.user_assigned_identity_rg : var.resource_group_name
}
