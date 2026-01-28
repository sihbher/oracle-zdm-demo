# ============================================================================
# Network Security Group for ZDM VM
# ============================================================================
# Creates NSG with rules for SSH access and Oracle communication
# Uses native azurerm resource due to AVM module complexity
# ============================================================================

resource "azurerm_network_security_group" "zdm" {
  name                = "${var.vm_name}-nsg"
  location            = data.azurerm_resource_group.zdm.location
  resource_group_name = data.azurerm_resource_group.zdm.name

  tags = local.common_tags
}

# Security Rule - Allow SSH from authorized IP ranges
resource "azurerm_network_security_rule" "allow_ssh" {
  name                        = "AllowSSH"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "22"
  source_address_prefixes     = local.allowed_ssh_sources
  destination_address_prefix  = "*"
  resource_group_name         = data.azurerm_resource_group.zdm.name
  network_security_group_name = azurerm_network_security_group.zdm.name
}

# Security Rule - Allow Oracle Database ports inbound (for Data Guard)
resource "azurerm_network_security_rule" "allow_oracle_inbound" {
  name                        = "AllowOracleInbound"
  priority                    = 110
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_ranges     = ["1521", "1522"]
  source_address_prefix       = "VirtualNetwork"
  destination_address_prefix  = "*"
  resource_group_name         = data.azurerm_resource_group.zdm.name
  network_security_group_name = azurerm_network_security_group.zdm.name
}

# Security Rule - Allow all outbound (for Oracle Database@Azure and internet)
resource "azurerm_network_security_rule" "allow_outbound" {
  name                        = "AllowOutbound"
  priority                    = 100
  direction                   = "Outbound"
  access                      = "Allow"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  resource_group_name         = data.azurerm_resource_group.zdm.name
  network_security_group_name = azurerm_network_security_group.zdm.name
}
