# ============================================================================
# Network Security Group (NSG) - Azure Verified Module (AVM)
# ============================================================================
# Deploys NSG with rules for SSH access and Oracle communication
# Uses Azure Verified Module for consistent, tested configuration
# 
# AVM Module: avm/res/network/network-security-group
# Reference: https://github.com/Azure/terraform-azurerm-avm-res-network-networksecuritygroup
# ============================================================================

module "nsg" {
  source = "Azure/avm-res-network-networksecuritygroup/azurerm"
  version = "0.5.1"

  # Naming and location
  name                = "${var.vm_name}-nsg"
  resource_group_name = data.azurerm_resource_group.zdm.name
  location            = data.azurerm_resource_group.zdm.location

  # Security rules
  security_rules = {
    # Allow SSH from authorized IP ranges
    AllowSSH = {
      name                       = "AllowSSH"
      priority                   = 100
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_range     = "22"
      source_address_prefixes    = local.allowed_ssh_sources
      destination_address_prefix = "*"
    }

    # Allow Oracle Database ports inbound (for Data Guard)
    AllowOracleInbound = {
      name                       = "AllowOracleInbound"
      priority                   = 110
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_ranges    = ["1521", "1522"]
      source_address_prefix      = "VirtualNetwork"
      destination_address_prefix = "*"
    }

    # Allow all outbound (for Oracle Database@Azure and internet)
    AllowOutbound = {
      name                       = "AllowOutbound"
      priority                   = 100
      direction                  = "Outbound"
      access                     = "Allow"
      protocol                   = "*"
      source_port_range          = "*"
      destination_port_range     = "*"
      source_address_prefix      = "*"
      destination_address_prefix = "*"
    }
  }

  # Tags
  tags = local.common_tags
}

# Associate NSG with NIC from AVM module
resource "azurerm_network_interface_security_group_association" "zdm" {
  network_interface_id      = module.vm.network_interfaces["primary"].id
  network_security_group_id = module.nsg.resource_id

  depends_on = [
    module.vm,
    module.nsg
  ]
}
