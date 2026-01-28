# Ansible Deployment Guide

Validated, step-by-step configuration of ZDM Service Host. Ensures each task completes successfully.

## Deployment Modes

Set via `DEPLOYMENT_MODE` in `.env`:

- **`fresh`** (default): Clean state → Terraform → Ansible
- **`ansible-only`**: Skip Terraform, reconfigure existing VM
- **`terraform-only`**: Infrastructure only, skip Ansible

## Quick Start

```bash
# Full deployment
./deploy-zdm.sh

# Reconfigure existing VM
DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh

# Infrastructure only
DEPLOYMENT_MODE=terraform-only ./deploy-zdm.sh
```

## What Ansible Does

### Step 1: User Setup (step1)
- Creates `zdm` group and `zdmuser`
- Sets up sudo access and resource limits
- Adds `zdmadmin` to `zdm` group for log access

### Step 2: OS Requirements (step2)
- Installs required packages (unzip, wget, curl, libnsl, etc.)
- Configures SELinux (permissive), firewall, kernel parameters

### Step 3: Network Configuration (step3)
- Configures /etc/hosts, DNS resolution
- Tests connectivity to target hosts

### Step 4: System Setup (step4)
- **Swap**: Creates 2GB swap file (Oracle requires 500MB minimum)
- **Disk**: Partitions and mounts data disk at /u01
- Creates directory structure: zdmhome, zdmbase, software, logs, temp

### Step 5: ZDM Installation (step5)
- Downloads ZDM from Azure Storage (Managed Identity)
- Extracts nested ZIP (V1051437-01.zip → zdm_home.zip)
- Runs installation, configures MySQL (port 8899)
- Generates certificates, starts ZDM service

### Step 6: SSH Key Setup (step6)
- Validates SSH keys are in RSA PEM format
- Generates 4096-bit RSA keys with no passphrase
- Sets correct permissions (600 private, 644 public)
- Creates backup of existing keys before modifications
- Generates deployment documentation with public key

## Granular Control

```bash
# Run specific steps
./deploy-zdm.sh --tags step4,step5

# Start from specific step
./deploy-zdm.sh --from-step step4

# Skip steps
./deploy-zdm.sh --skip-tags step1,step2
```

## Common Scenarios

```bash
# Fix swap and reinstall ZDM
DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh --tags step4,step5

# Configure SSH keys for ZDM automation
DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh --tags step6

# Network configuration only
DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh --tags step3

# Install ZDM and configure SSH keys
DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh --from-step step5
```

## Validation

All tasks include validation:
- ✅ Oracle Linux 8, minimum 4GB RAM, 20GB+ root disk
- ✅ Data disk available, swap >= 500MB
- ✅ Required packages installed, ZDM service running

## Troubleshooting

```bash
# View logs on VM
ssh zdmadmin@<VM_IP>
sudo tail -f /u01/app/zdmbase/crsdata/*/rhp/logs/*.log
cat /u01/app/logs/zdm_installation_summary.txt

# Re-run failed step
DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh --tags step5
```

Playbook is **idempotent** - safe to re-run.
