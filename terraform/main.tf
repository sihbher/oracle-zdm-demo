# ============================================================================
# Oracle Zero Downtime Migration (ZDM) Service Host Deployment
# ============================================================================
# This Terraform configuration deploys a dedicated VM to run Oracle ZDM
# for orchestrating database migrations to Oracle Database@Azure
#
# DEPLOYMENT APPROACH:
# - Incremental deployment (Resource Group and VNet already exist)
# - Uses Azure Verified Modules (AVM) where possible
# - Uses native azurerm resources for VM to avoid complexity
# ============================================================================

# Local values for common configurations
locals {
  # Deployment timestamp (EST - UTC-5)
  deployment_timestamp_utc = timestamp()
  deployment_timestamp_est = timeadd(local.deployment_timestamp_utc, "-5h")
  
  # Common tags to be applied to all resources
  common_tags = merge(
    var.tags,
    {
      "DeploymentType" = "Incremental"
      "ManagedBy"      = "Terraform-AVM"
      "project"        = "oracle"
      "owner"          = "Gerry"
      "deployment"     = "Terraform"
      "CreatedAt"      = "${formatdate("YYYY-MM-DD hh:mm:ss", local.deployment_timestamp_est)} EST"
      "CreatedDate"    = formatdate("YYYY-MM-DD", local.deployment_timestamp_est)
      "CreatedTime"    = formatdate("hh:mm:ss", local.deployment_timestamp_est)
    }
  )

  # Auto-calculate subnet address prefix if not provided
  # Finds the first available /24 subnet that's not already in use
  subnet_address_prefix = var.subnet_address_prefix != null ? var.subnet_address_prefix : (
    # Get existing subnet prefixes
    local.available_subnet_prefix
  )

  # Extract all existing subnet address prefixes
  existing_subnet_prefixes = [
    for subnet in data.azurerm_subnet.existing : subnet.address_prefixes[0]
  ]

  # Auto-detect public IP if allowed_ssh_sources not provided
  # Uses ipify API to get current public IP and creates /32 CIDR
  detected_public_ip = jsondecode(data.curl.public_ip.response).ip
  allowed_ssh_sources = var.allowed_ssh_sources != null ? var.allowed_ssh_sources : [
    "${local.detected_public_ip}/32"
  ]

  # Calculate the first available /24 subnet
  # Try subnets 0-254 until we find one not in use
  available_subnet_prefix = coalesce([
    for i in range(0, 255) : cidrsubnet(
      data.azurerm_virtual_network.zdm.address_space[0],
      24 - tonumber(split("/", data.azurerm_virtual_network.zdm.address_space[0])[1]),
      i
      ) if !contains(local.existing_subnet_prefixes, cidrsubnet(
        data.azurerm_virtual_network.zdm.address_space[0],
        24 - tonumber(split("/", data.azurerm_virtual_network.zdm.address_space[0])[1]),
        i
    ))
  ]...)
}
