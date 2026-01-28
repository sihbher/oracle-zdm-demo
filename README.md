# Oracle Zero Downtime Migration (ZDM) Service Host - Azure Deployment

✅ **Production-Ready** - Fully automated Terraform + Ansible deployment of Oracle ZDM 21.5.2 Service Host on Azure.

## Status

- ✅ **Validated**: Full ZDM installation tested and working
- ✅ **Automated**: One-command deployment with granular control
- ✅ **Complete**: Handles swap space, packages, permissions, and service startup
- ✅ **Documented**: Comprehensive troubleshooting and runbook

## Quick Start

```bash
# 1. Configure
cp .env.example .env
nano .env  # Edit with your Azure values

# 2. Deploy everything (3-5 minutes)
DEPLOYMENT_MODE=fresh ./deploy-zdm.sh

# 3. Validate
ssh zdmadmin@<VM_IP> "sudo su - zdmuser -c 'zdmcli query image'"
```

## Features

- **🎯 One-Command Deploy**: Full infrastructure + ZDM installation in one script
- **🔧 Granular Control**: Step-by-step execution (`--from-step`, `--tags`, `--skip-tags`)
- **💾 Swap Management**: Auto-configures 2GB swap for Oracle installer
- **📦 Package Management**: Handles all dependencies including libnsl
- **🔐 Security**: Managed Identity for Azure Storage, SSH key auth, NSG rules
- **📊 Azure Download**: Direct download from Azure Storage using Managed Identity
- **♻️ Idempotent**: Safe to re-run, detects existing installations
- **🏷️ Three Deployment Modes**: fresh, ansible-only, terraform-only

## Architecture

### Infrastructure Diagram

![Azure Architecture Diagram](./diagrams/azure-architecture.png)

> 📋 **Diagram Source**: [azure-architecture.drawio](./diagrams/azure-architecture.drawio) - Open with Draw.io for editing

The diagram shows the complete Azure infrastructure deployed by Terraform and configured by Ansible:
- **Azure Resources**: Resource Group, VNet, Subnet, NSG, Public IP, VM, Managed Disks, Managed Identity
- **Security Features**: JIT SSH Access Policy, Auto-Shutdown Schedule, Network Security Rules
- **Ansible Configuration**: 6-step automated configuration (User, OS, Network, System, ZDM Install, SSH Keys)
- **Control Plane Architecture**: Execution from external laptop/bastion

### VM Configuration

Oracle Linux 8 VM with ZDM 21.5.2, 2GB swap, automated package installation, and service configuration.

```
VM: Standard_D4s_v3 (4 vCPUs, 16GB RAM)
├── OS Disk: 64GB Premium SSD
├── Data Disk: 128GB Premium SSD → /u01
├── Swap: 2GB file (/swapfile)
├── ZDM Home: /u01/app/zdmhome
├── ZDM Base: /u01/app/zdmbase
└── Software: /u01/app/software
```

## Deployment Modes

Configure via `DEPLOYMENT_MODE` in `.env`:

- **`fresh`**: Full deployment (Terraform + Ansible) - default
- **`ansible-only`**: Reconfigure existing VM (skip Terraform)
- **`terraform-only`**: Infrastructure only (skip Ansible)

## Advanced Usage

### Granular Execution Control

```bash
# Start from specific step
./deploy-zdm.sh --from-step step4

# Run specific tags
./deploy-zdm.sh --tags step4,step5

# Skip specific tags
./deploy-zdm.sh --skip-tags step1,step2
```

**Available Steps:**
- `step1`: User and group setup
- `step2`: OS requirements and packages
- `step3`: Network configuration
- `step4`: System setup (swap, disk)
- `step5`: ZDM installation
- `step6`: SSH key configuration (RSA PEM format)

### Usage Examples

```bash
# Scenario 1: Fresh install from ZDM download
DEPLOYMENT_MODE=fresh ./deploy-zdm.sh --from-step step5

# Scenario 2: Fix network issues only
DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh --tags step3

# Scenario 3: Reconfigure swap and reinstall ZDM
DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh --tags step4,step5

# Scenario 4: Install ZDM on pre-configured VM
DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh --from-step step5
```

See `./deploy-zdm.sh --help` for complete documentation.

## Prerequisites

- Azure subscription with existing Resource Group and VNet
- Terraform >= 1.5.0
- Ansible >= 2.15
- Azure CLI (authenticated: `az login`)
- SSH key pair (RSA format)
- **ZDM Software**: Download from Oracle and place in `./software/` directory
  - See **[ZDM Download Guide](./docs/ZDM_DOWNLOAD_GUIDE.md)** for detailed instructions
  - Oracle ZDM Downloads: https://www.oracle.com/database/technologies/rac/zdm-downloads.html

## VM Access

```bash
ssh zdmadmin@<VM_IP>

# Validate ZDM
sudo su - zdmuser -c 'zdmcli query image'

# Start ZDM service
sudo su - zdmuser -c '/u01/app/zdmhome/bin/zdmservice start'
```

## Deployed Resources

| Resource | Configuration |
|----------|--------------|
| VM | Standard_D4s_v3 (4 vCPU, 16GB RAM) |
| OS Disk | 64GB Premium SSD |
| Data Disk | 128GB Premium SSD mounted at /u01 |
| Swap | 2GB file at /swapfile |
| Network | Static Public IP, NSG with SSH rules |
| JIT Access | 3-hour SSH access policy |
| ZDM Version | 21.5.2 |

## Post-Deployment

ZDM is installed and configured. Service should be running:

```bash
# Check service status
ssh zdmadmin@<VM_IP> "sudo su - zdmuser -c '/u01/app/zdmhome/bin/zdmservice status'"

# View logs
ssh zdmadmin@<VM_IP> "sudo tail -f /u01/app/zdmbase/crsdata/*/rhp/logs/*.log"
```

## Configuration Files

- **Environment**: `.env` - Main configuration file
- **Terraform**: `terraform/terraform.tfvars` - Infrastructure variables
- **Ansible**: `ansible/group_vars/zdm_hosts.yml` - ZDM configuration

## Troubleshooting

### Installation Failed

```bash
# Re-run ZDM installation only
DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh --tags step5

# View installation logs on VM
ssh zdmadmin@<VM_IP> "sudo tail -100 /u01/app/zdmbase/crsdata/*/rhp/logs/runInstaller*.out"
```

### Swap Issues

```bash
# Verify swap
ssh zdmadmin@<VM_IP> "free -h"
ssh zdmadmin@<VM_IP> "swapon --show"

# Recreate swap
DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh --tags step4
```

### Network Issues

```bash
# Fix network configuration
DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh --tags step3
```

## Cost Estimation

| Resource | Monthly Cost (East US) |
|----------|------------------------|
| VM (D4s_v3, 730hrs) | ~$140 |
| Disks (64GB + 128GB) | ~$30 |
| Network (IP + traffic) | ~$6 |
| **Total** | **~$176/month** |

💡 **Save costs**: Enable auto-shutdown (default: 10 PM EST) or deallocate VM when not in use.

## Project Structure

```
├── deploy-zdm.sh              # Master deployment script
├── .env                       # Configuration (from .env.example)
├── terraform/                 # Infrastructure as Code
│   ├── main.tf               # Provider, VM, disks
│   ├── nsg.tf                # Network security
│   └── terraform.tfvars      # Variables
├── ansible/                   # Configuration automation
│   ├── playbook.yml          # Main playbook (5 roles)
│   ├── group_vars/           # Global variables
│   └── roles/                # Modular roles
│       ├── zdm_user_setup/   # Users, groups, dirs
│       ├── zdm_os_requirements/ # Packages, kernel
│       ├── zdm_network_config/  # Network, DNS
│       ├── system_setup/     # Swap, disk partitioning
│       └── zdm_install/      # ZDM download & install
└── deploy/lib/               # Deployment modules
    ├── common.sh             # Helpers, validation
    ├── terraform.sh          # Terraform operations
    └── ansible.sh            # Ansible execution
```

## Key Implementation Details

### Resolved Issues
- ✅ Oracle installer swap requirement (500MB minimum)
- ✅ Nested ZIP structure (V1051437-01.zip → zdm_home.zip)
- ✅ Package dependencies (libnsl for OL8)
- ✅ Group permissions for log access
- ✅ Installation command syntax corrections
- ✅ Directory cleanup for incomplete installations

### Technical Notes
- Installation uses `zdm_home.zip` (internal ZIP, not outer wrapper)
- Command format: `zdminstall.sh setup oraclehome=X oraclebase=Y ziploc=Z -zdm`
- MySQL runs on port 8899
- Service user: `zdmuser`, Admin user: `zdmadmin`
- Logs: `/u01/app/zdmbase/crsdata/*/rhp/logs/`

## References

- [Oracle ZDM Documentation](https://docs.oracle.com/en/database/oracle/zero-downtime-migration/)
- **[ZDM Download Guide](./docs/ZDM_DOWNLOAD_GUIDE.md)** - How to download and prepare ZDM software
- [deploy-zdm.sh help](./deploy-zdm.sh) - Run `./deploy-zdm.sh --help` for detailed usage
- [Ansible Roles](./ansible/roles/) - Individual role documentation
- [Terraform Modules](./terraform/) - Infrastructure code
- [Migration Preparation Scripts](./prepare-migration-db-01.sh) - Source DB preparation automation

## License

MIT License - Free to use and modify for Oracle ZDM deployments.
