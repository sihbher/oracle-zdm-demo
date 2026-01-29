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


