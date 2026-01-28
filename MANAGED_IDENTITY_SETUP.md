# Managed Identity Configuration

## Overview

Deployment automatically fetches Managed Identity Resource ID from Azure and passes it through deploy script → Terraform → Ansible.

## How It Works

1. **Deploy Script**: Calls `fetch_managed_identity_id()` after loading `.env`
2. **Common Functions**: `fetch_managed_identity_id()` retrieves full Resource ID via `az identity show`
3. **Terraform**: `generate_terraform_tfvars()` creates `terraform.tfvars` with dynamic identity ID
4. **Ansible**: Passes identity ID via `--extra-vars "vm_user_assigned_identity_id=${USER_ASSIGNED_IDENTITY_ID}"`

## Configuration

In `.env`:
```bash
ZDM_SOFTWARE_RG="your-rg"
ZDM_USER_ASSIGNED_IDENTITY="id-zdm-storage"
ZDM_STORAGE_ACCOUNT="yourstorageaccount"
ZDM_STORAGE_CONTAINER="zdm"
```

## Implementation

### Terraform (`terraform/vm.tf`)
```hcl
identity {
  type         = "UserAssigned"
  identity_ids = var.user_assigned_identity_id != "" ? [var.user_assigned_identity_id] : []
}
```

### Ansible (`ansible/roles/zdm_install/tasks/main.yml`)
```yaml
- name: Get IMDS token
  uri:
    url: "http://169.254.169.254/metadata/identity/oauth2/token?...&msi_res_id={{ vm_user_assigned_identity_id }}"
    headers:
      Metadata: "true"
```

## Key Features

- ✅ Automatic Resource ID retrieval
- ✅ Casing fix for Azure bug (resourcegroups → resourceGroups)
- ✅ Error handling and validation
- ✅ Works across deployment modes
