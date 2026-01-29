# ============================================================================
# Variable Definitions for ZDM Service Host Deployment
# ============================================================================

# ----------------------------------------------------------------------------
# Resource Group Variables
# ----------------------------------------------------------------------------

variable "resource_group_name" {
  description = "Name of the resource group for ZDM resources"
  type        = string
  default     = "rg-zdm-service-host"
}

variable "location" {
  description = "Azure region for resource deployment"
  type        = string
  default     = "eastus"
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default = {
    Environment = "Migration"
    Purpose     = "Oracle-ZDM"
    ManagedBy   = "Terraform"
  }
}

# ----------------------------------------------------------------------------
# Network Variables
# ----------------------------------------------------------------------------

variable "vnet_name" {
  description = "Name of the virtual network"
  type        = string
  default     = "vnet-zdm"
}

variable "vnet_address_space" {
  description = "Address space for the virtual network"
  type        = string
  default     = "10.2.0.0/16"
}

variable "subnet_name" {
  description = "Name of the subnet for ZDM VM"
  type        = string
  default     = "subnet-zdm"
}

variable "subnet_address_prefix" {
  description = "Address prefix for ZDM subnet (optional - auto-calculated from VNet address space if not provided)"
  type        = string
  default     = null
}

variable "allowed_ssh_sources" {
  description = "List of source IP ranges allowed to SSH to ZDM VM (optional - auto-detects your public IP if not provided)"
  type        = list(string)
  default     = null
}

# ----------------------------------------------------------------------------
# VM Variables
# ----------------------------------------------------------------------------

variable "vm_name" {
  description = "Name of the ZDM Service Host VM"
  type        = string
  default     = "vm-zdm-host"
}

variable "vm_size" {
  description = "Azure VM size for ZDM Service Host (min: Standard_D2s_v3, recommended: Standard_D4s_v3)"
  type        = string
  default     = "Standard_D4s_v3"
}

variable "admin_username" {
  description = "Admin username for the VM"
  type        = string
  default     = "zdmadmin"
}

variable "ssh_public_key" {
  description = "SSH public key content for VM access (alternative to ssh_private_key_file)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "ssh_private_key_file" {
  description = "Path to SSH private key file (public key will be derived from it)"
  type        = string
  default     = "~/.ssh/id_rsa"
}

# ----------------------------------------------------------------------------
# Operating System Configuration
# ----------------------------------------------------------------------------

variable "os_type" {
  description = "Operating system type for the virtual machine"
  type        = string
  default     = "Linux"

  validation {
    condition     = contains(["Linux"], var.os_type)
    error_message = "OS type must be 'Linux'."
  }
}

# ----------------------------------------------------------------------------
# Managed Identity for Binary Downloads
# ----------------------------------------------------------------------------

variable "user_assigned_identity_name" {
  description = "Name of the existing user-assigned managed identity for downloading binaries from Azure Storage"
  type        = string
  default     = ""
}

variable "user_assigned_identity_rg" {
  description = "Resource group containing the user-assigned managed identity (defaults to vm resource group if not specified)"
  type        = string
  default     = ""
}

variable "user_assigned_identity_id" {
  description = "Full Azure Resource ID of the user-assigned managed identity (e.g., /subscriptions/.../resourceGroups/.../providers/Microsoft.ManagedIdentity/userAssignedIdentities/...)"
  type        = string
  default     = ""
}

# ----------------------------------------------------------------------------
# Oracle Linux Variables
# ----------------------------------------------------------------------------

variable "oracle_linux_publisher" {
  description = "Publisher for Oracle Linux image"
  type        = string
  default     = "Oracle"
}

variable "oracle_linux_offer" {
  description = "Offer for Oracle Linux image"
  type        = string
  default     = "Oracle-Linux"
}

variable "oracle_linux_sku" {
  description = "Oracle Linux SKU version (8 or ol810-lvm-gen2)"
  type        = string
  default     = "ol810-lvm-gen2"
}

variable "oracle_linux_version" {
  description = "Oracle Linux image version"
  type        = string
  default     = "latest"
}

# ----------------------------------------------------------------------------
# Disk Variables
# ----------------------------------------------------------------------------

variable "os_disk_type" {
  description = "Storage account type for OS disk (Premium_LRS or StandardSSD_LRS)"
  type        = string
  default     = "Premium_LRS"
}

variable "os_disk_size_gb" {
  description = "Size of the OS disk in GB"
  type        = number
  default     = 256
}

variable "data_disk_type" {
  description = "Storage account type for data disk (Premium_LRS or StandardSSD_LRS)"
  type        = string
  default     = "Premium_LRS"
}

variable "data_disk_size_gb" {
  description = "Size of the data disk for ZDM software and logs in GB"
  type        = number
  default     = 256
}

variable "encryption_at_host_enabled" {
  type        = bool
  default     = false
  description = "(Optional) Should all of the disks (including the temp disk) attached to this Virtual Machine be encrypted by enabling Encryption at Host?. Make sure your subscription supports this feature before turn it on"
}


# ----------------------------------------------------------------------------
# ZDM Setup Variables
# ----------------------------------------------------------------------------

variable "enable_auto_setup" {
  description = "Enable automatic ZDM initial setup via VM extension"
  type        = bool
  default     = true
}
# ----------------------------------------------------------------------------
# JIT Access Policy Variables
# ----------------------------------------------------------------------------

variable "jit_enabled" {
  description = "Enable Just-In-Time VM access policy"
  type        = bool
  default     = true
}

variable "jit_max_duration_hours" {
  description = "Maximum duration in hours for JIT access requests"
  type        = number
  default     = 3

  validation {
    condition     = var.jit_max_duration_hours >= 1 && var.jit_max_duration_hours <= 24
    error_message = "JIT duration must be between 1 and 24 hours."
  }
}

variable "jit_allowed_ports" {
  description = "List of ports to allow via JIT access"
  type = list(object({
    number   = number
    protocol = string
  }))
  default = [
    {
      number   = 22
      protocol = "TCP"
    }
  ]
}

# ----------------------------------------------------------------------------
# Auto-Shutdown Schedule Variables
# ----------------------------------------------------------------------------

variable "enable_auto_shutdown" {
  description = "Enable automatic VM shutdown schedule"
  type        = bool
  default     = true
}

variable "auto_shutdown_time" {
  description = "Time to automatically shutdown the VM (24-hour format HH:MM)"
  type        = string
  default     = "2200"

  validation {
    condition     = can(regex("^([0-1][0-9]|2[0-3])[0-5][0-9]$", var.auto_shutdown_time))
    error_message = "Auto-shutdown time must be in HHMM format (e.g., 2200 for 10:00 PM)."
  }
}

variable "auto_shutdown_timezone" {
  description = "Timezone for auto-shutdown schedule (e.g., 'Eastern Standard Time', 'UTC')"
  type        = string
  default     = "Eastern Standard Time"
}

variable "auto_shutdown_notification_enabled" {
  description = "Enable email notification before auto-shutdown"
  type        = bool
  default     = false
}

variable "auto_shutdown_notification_email" {
  description = "Email address to send notification before auto-shutdown (required if notification enabled)"
  type        = string
  default     = ""
}

variable "auto_shutdown_notification_minutes" {
  description = "Minutes before shutdown to send notification"
  type        = number
  default     = 30

  validation {
    condition     = var.auto_shutdown_notification_minutes >= 15 && var.auto_shutdown_notification_minutes <= 120
    error_message = "Notification time must be between 15 and 120 minutes."
  }
}

# ----------------------------------------------------------------------------
# Availability Zone Variables
# ----------------------------------------------------------------------------

variable "availability_zone" {
  description = "Availability zone for the VM (1, 2, or 3). If null, a random zone will be selected."
  type        = number
  default     = null

  validation {
    condition     = var.availability_zone == null || (var.availability_zone >= 1 && var.availability_zone <= 3)
    error_message = "Availability zone must be 1, 2, or 3, or null for random selection."
  }
}
