# ============================================================================
# Just-In-Time (JIT) SSH Access Policy
# ============================================================================
# Creates JIT network access policy for secure SSH access to ZDM VM
# Policy defines the rules; access requests are made via Azure Security API
# ============================================================================

# Get current subscription details
data "azurerm_client_config" "current" {}

# JIT SSH Access Policy for ZDM VM
resource "azapi_resource" "jit_ssh_policy" {
  count = var.jit_enabled ? 1 : 0

  name                      = "JIT-SSH-Policy-${var.vm_name}"
  parent_id                 = "${data.azurerm_resource_group.zdm.id}/providers/Microsoft.Security/locations/${data.azurerm_resource_group.zdm.location}"
  type                      = "Microsoft.Security/locations/jitNetworkAccessPolicies@2020-01-01"
  schema_validation_enabled = false

  body = {
    kind = "Basic"
    properties = {
      virtualMachines = [{
        id = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/resourceGroups/${data.azurerm_resource_group.zdm.name}/providers/Microsoft.Compute/virtualMachines/${azurerm_linux_virtual_machine.zdm.name}"
        ports = [
          for port in var.jit_allowed_ports : {
            number                     = port.number
            protocol                   = port.protocol
            allowedSourceAddressPrefix = "*"
            maxRequestAccessDuration   = "PT${var.jit_max_duration_hours}H"
          }
        ]
      }]
    }
  }

  tags = local.common_tags

  depends_on = [
    azurerm_linux_virtual_machine.zdm
  ]
}
