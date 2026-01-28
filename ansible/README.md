# Oracle ZDM Ansible Automation

Automated deployment of Oracle Zero Downtime Migration (ZDM) prerequisites and installation based on **ZDM_Runbook_Comments.md** best practices.

## 📋 Overview

This Ansible automation implements **Section 3.1** and **Section 3.2** from the ZDM Runbook using a **single unified playbook**.

### What Gets Configured

**Section 3.1: User and Directory Setup**
- ✅ ZDM user and group with consistent UID/GID (54321/54322)
- ✅ Directory structure (/u01/app/zdmhome, /u01/app/zdmbase, /u01/app/software)
- ✅ Environment variables (ZDM_HOME, ZDM_BASE) with aliases
- ✅ Resource limits (nofile: 65536, nproc: 16384, stack: 32768)
- ✅ Sudo access with minimal privileges

**Section 3.2: OS Requirements**
- ✅ OS validation (Oracle Linux 7/8, RHEL 8)
- ✅ Storage verification (100GB minimum)
- ✅ Required packages (glibc-devel, expect, unzip, libaio, perl, gcc, etc.)
- ✅ SELinux configuration (permissive mode)
- ✅ Kernel parameters (network tuning for large migrations)
- ✅ Firewall rules (ports 8897-8899, 5000-7000)
- ✅ Time synchronization (chronyd)

**Section 3.2: Network Configuration**
- ✅ /etc/hosts entries (ZDM, source, target hosts)
- ✅ Name resolution validation
- ✅ Connectivity tests (ping, port checks)
- ✅ MTU path discovery for Azure

## 🚀 Quick Start

### 1. Configure Your Environment

Edit `inventory/hosts.ini`:

```ini
[zdm_service_hosts]
zdmhost ansible_host=10.0.1.10 ansible_user=root

[source_db_hosts]
onphost ansible_host=10.0.2.10 ansible_user=root

[target_db_hosts]
exadbazure1 ansible_host=10.1.2.10 ansible_user=opc
exadbazure2 ansible_host=10.1.2.11 ansible_user=opc
```

### 2. Customize Variables (Optional)

Edit `group_vars/zdm_hosts.yml` to customize UIDs, paths, packages, network settings, etc.

### 3. Run the Playbook

```bash
# 🎯 SINGLE COMMAND - Complete deployment
ansible-playbook -i inventory/hosts.ini playbook.yml

# Dry-run to see what would change
ansible-playbook -i inventory/hosts.ini playbook.yml --check

# Verbose mode for troubleshooting
ansible-playbook -i inventory/hosts.ini playbook.yml -vvv
```

## 🏷️ Using Tags

Run specific sections only:

```bash
# All prerequisites (Sections 3.1 + 3.2)
ansible-playbook -i inventory/hosts.ini playbook.yml --tags "prerequisites"

# Section 3.1 only - User setup
ansible-playbook -i inventory/hosts.ini playbook.yml --tags "user"

# Section 3.2 only - OS requirements
ansible-playbook -i inventory/hosts.ini playbook.yml --tags "os"

# Section 3.2 only - Network configuration
ansible-playbook -i inventory/hosts.ini playbook.yml --tags "network"

# Install ZDM software (when role is available)
ansible-playbook -i inventory/hosts.ini playbook.yml --tags "install"
```

### Available Tags

| Tag | Description | Section |
|-----|-------------|---------|
| `prerequisites` | All prerequisite tasks | 3.1 + 3.2 |
| `user` / `section-3.1` | User and directory setup | 3.1 |
| `os` / `packages` | OS requirements | 3.2 |
| `network` / `hosts` | Network configuration | 3.2 |
| `section-3.2` | All Section 3.2 tasks | 3.2 |
| `system` | Additional system setup | Optional |
| `install` | ZDM software installation | Optional |

## 📁 Project Structure

```
ansible/
├── playbook.yml                    # 🎯 MAIN UNIFIED PLAYBOOK
├── group_vars/
│   └── zdm_hosts.yml              # Global configuration variables
├── inventory/
│   └── hosts.ini                  # Infrastructure inventory
└── roles/
    ├── zdm_user_setup/            # Section 3.1: User/directory setup
    │   ├── tasks/main.yml         # - 9 validation checks
    │   ├── defaults/main.yml      # - User, group, directories
    │   └── handlers/main.yml      # - Environment variables
    ├── zdm_os_requirements/       # Section 3.2: OS configuration
    │   ├── tasks/main.yml         # - 8 validation checks
    │   ├── defaults/main.yml      # - Packages, kernel, firewall
    │   ├── handlers/main.yml      # - SELinux, time sync
    │   └── templates/
    │       └── chrony.conf.j2
    └── zdm_network_config/        # Section 3.2: Network setup
        ├── tasks/main.yml         # - 6 validation checks
        └── defaults/main.yml      # - /etc/hosts, DNS, connectivity
```

## ✅ Validation Checks

Each role includes comprehensive validation (23 checks total):

**zdm_user_setup** (9 checks):
- ✓ OS version and privileges
- ✓ Group/user creation with correct UID/GID
- ✓ Directory permissions and ownership
- ✓ Environment variables
- ✓ Resource limits
- ✓ Sudo configuration

**zdm_os_requirements** (8 checks):
- ✓ OS distribution validation
- ✓ Storage capacity (100GB min)
- ✓ Package installation
- ✓ SELinux status
- ✓ Kernel parameters
- ✓ Firewall rules
- ✓ Time synchronization (drift < 5s)

**zdm_network_config** (6 checks):
- ✓ /etc/hosts configuration
- ✓ DNS resolution (forward/reverse)
- ✓ Connectivity (ping, TCP ports)
- ✓ NSSwitch order (files before dns)
- ✓ MTU path discovery

## 📊 Post-Execution Report

After execution, a comprehensive report is saved:

```
/var/log/zdm_deployment_report_YYYYMMDDTHHMMSS.txt
```

Includes:
- System information (OS, CPU, memory)
- User configuration details
- Directory structure validation
- OS requirements status
- Network configuration
- Validation results
- **Next steps** and recommendations

## 🔧 Troubleshooting

### Package Installation Fails
```bash
yum repolist enabled
yum install -y glibc-devel expect unzip libaio perl
```

### Firewall Issues
```bash
systemctl status firewalld
firewall-cmd --permanent --add-port=8897-8899/tcp
firewall-cmd --reload
```

### Time Sync Issues
```bash
systemctl status chronyd
chronyc -a makestep
chronyc sources -v
```

### Storage Validation Fails
```bash
df -h /u01
# Consider creating LVM for /u01 if needed
```

### Permission Denied
```bash
ansible-playbook -i inventory/hosts.ini playbook.yml --become
# Or
ansible-playbook -i inventory/hosts.ini playbook.yml --ask-become-pass
```

## 📝 Next Steps After Prerequisites

### 1. Verify Installation
```bash
ssh root@zdmhost
su - zdmuser
. ~/.zdm_env
echo $ZDM_HOME  # Should show /u01/app/zdmhome
```

### 2. Download ZDM Software
```bash
cd /u01/app/software
# Download from: https://www.oracle.com/database/technologies/rac/zdm-downloads.html
sha256sum zdm21.4.zip  # Verify checksum
```

### 3. Configure SSH Keys (Section 4.2)
```bash
# Generate RSA key in PEM format (no passphrase)
ssh-keygen -t rsa -b 4096 -m PEM -f ~/.ssh/id_rsa_zdm -N ""

# Distribute to hosts
ssh-copy-id -i ~/.ssh/id_rsa_zdm.pub onpuser@onphost
ssh-copy-id -i ~/.ssh/id_rsa_zdm.pub opc@exadbazure1
ssh-copy-id -i ~/.ssh/id_rsa_zdm.pub opc@exadbazure2

# Test connectivity
ssh -i ~/.ssh/id_rsa_zdm onpuser@onphost "hostname"
```

### 4. Install ZDM Software (Section 4.1)
```bash
cd /u01/app/software
unzip -q zdm21.4.zip

./zdminstall.sh setup \
  oraclehome=/u01/app/zdmhome \
  oraclebase=/u01/app/zdmbase \
  ziploc=/u01/app/software/zdm_home.zip \
  --zdm

# As root:
/u01/app/zdmhome/inventory/orainstRoot.sh
/u01/app/zdmhome/root.sh

# Start service (as zdmuser):
$ZDM_HOME/bin/zdmservice start
$ZDM_HOME/bin/zdmservice status
```

## 🔐 Security Best Practices Implemented

✅ Specific UID/GID for consistency (54321/54322)  
✅ Minimal sudo privileges (no full root)  
✅ Resource limits to prevent DoS  
✅ Firewall rules for ZDM ports only  
✅ SELinux permissive (ZDM requirement)  
✅ SSH directory with 700 permissions  
✅ Password aging policy (90 days)  
✅ Time synchronization enforced  

## 📚 References

- **Source**: [ZDM_Runbook_Comments.md](../ZDM_Runbook_Comments.md)
- **Oracle ZDM Docs**: https://docs.oracle.com/en/database/oracle/zero-downtime-migration/
- **Downloads**: https://www.oracle.com/database/technologies/rac/zdm-downloads.html
- **Support**: Doc ID 2463574.1 (ZDM Compatibility Matrix)

---

**Version**: 2.0  
**Last Updated**: January 27, 2026  
**Maintained By**: CSU Migration Factory Team
