# ZDM Installation Role

This role implements **Section 4.1** of the ZDM Runbook: Configure/Deploy (Install ZDM Software).

## Overview

The role automatically handles ZDM software acquisition and installation using an intelligent multi-strategy approach:

1. **Check existing files** - Verifies if ZDM is already in `/u02/software/`
2. **Try direct download** - If VM has internet access, attempts direct download from Oracle
3. **Upload from local** - If download fails, uploads from Ansible controller
4. **Extract and install** - Unzips and installs ZDM software
5. **Configure and start** - Sets environment and starts ZDM service

## Prerequisites

Before running this role, ensure:
- ✅ `zdm_user_setup` role has completed (zdmuser and zdm group exist)
- ✅ `zdm_os_requirements` role has completed (packages installed)
- ✅ `/u02/software` directory exists with proper permissions

## Usage Options

### Option 1: Manual Upload (Recommended for Oracle SSO)

1. Download ZDM from Oracle:
   ```bash
   # Visit: https://www.oracle.com/database/technologies/rac/zdm-downloads.html
   # Download: zdm-21.4.zip (or latest version)
   ```

2. Upload to VM:
   ```bash
   scp zdm-21.4.zip zdmadmin@<VM_IP>:/u02/software/
   ```

3. Run playbook:
   ```bash
   ansible-playbook -i inventory/hosts.ini playbook.yml --tags section-4.1
   ```

### Option 2: Upload from Ansible Controller

1. Download ZDM to your local machine

2. Set variable in `group_vars/zdm_hosts.yml`:
   ```yaml
   zdm_local_file_path: "/Users/yourname/Downloads/zdm-21.4.zip"
   ```

3. Run playbook:
   ```bash
   ansible-playbook -i inventory/hosts.ini playbook.yml --tags section-4.1
   ```

### Option 3: Direct Download (if VM has internet + Oracle credentials)

1. Set variables in `group_vars/zdm_hosts.yml`:
   ```yaml
   zdm_download_url: "https://download.oracle.com/otn/linux/zdm/zdm-21.4.zip"
   oracle_download_cookie: "oraclelicense=accept-securebackup-cookie"
   ```

2. Run playbook:
   ```bash
   ansible-playbook -i inventory/hosts.ini playbook.yml --tags section-4.1
   ```

## Variables

### Required Variables (in `group_vars/zdm_hosts.yml`)

| Variable | Default | Description |
|----------|---------|-------------|
| `zdm_home` | `/u01/app/zdmhome` | ZDM installation directory |
| `zdm_base` | `/u01/app/zdmbase` | ZDM base directory |
| `zdm_version` | `21.4` | ZDM version |
| `zdm_filename` | `zdm-21.4.zip` | ZDM zip filename |

### Optional Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `zdm_local_file_path` | undefined | Path to ZDM zip on Ansible controller |
| `zdm_download_url` | undefined | Direct download URL from Oracle |
| `oracle_download_cookie` | undefined | Oracle SSO authentication cookie |
| `zdm_cleanup_temp` | `true` | Remove temp extraction directory after install |

## Workflow

```
┌─────────────────────────────────────────┐
│  Check for ZDM in /u02/software/        │
└────────────┬────────────────────────────┘
             │
             ├─ Found? ─────────────────┐
             │                          │
             ├─ Not Found               │
             │                          │
             ├─ Check VM internet ──┐   │
             │                      │   │
             │                      ├─ YES: Try direct download
             │                      │   │
             │                      └─ NO: Upload from local
             │                          │
             └──────────────────────────┘
                          │
                   Extract & Install
                          │
                   Configure & Start
                          │
                      Validate
```

## What Gets Installed

After successful execution:

```
/u01/app/
├── zdmhome/
│   ├── bin/
│   │   ├── zdmcli          # ZDM command-line interface
│   │   ├── zdmserver       # ZDM server
│   │   └── zdmservice      # ZDM service manager
│   └── zdm/
│       ├── conf/           # Configuration files
│       └── template/       # Response file templates
└── zdmbase/
    ├── crsdata/            # Logs and metadata
    └── chkbase/            # Jobs and schedules

/u02/
├── software/
│   └── zdm-21.4.zip        # Downloaded ZDM software
├── logs/
│   └── zdm_installation_summary.txt
└── temp/                   # Cleaned up after install
```

## Environment Configuration

The role automatically sets up zdmuser's environment:

```bash
# /home/zdmuser/.bash_profile
export ZDM_HOME=/u01/app/zdmhome
export ORACLE_BASE=/u01/app/zdmbase
export PATH=$ZDM_HOME/bin:$PATH
```

## Service Management

ZDM service is automatically started. Manual management:

```bash
# As zdmuser
zdmservice status
zdmservice start
zdmservice stop
```

## Validation

After installation, verify:

```bash
# Switch to zdmuser
sudo su - zdmuser

# Check ZDM version
zdmcli query image

# Check service status
zdmservice status

# Expected output:
# Running: true
# Transferport: 5000-7000
# RMI port: 8897
# HTTP port: 8898
```

## Troubleshooting

### Issue: "ZDM SOFTWARE NOT FOUND"

**Solution**: Choose one of the three options above to provide ZDM software.

### Issue: Direct download fails with authentication error

**Cause**: Oracle downloads require SSO authentication

**Solution**: Use Option 1 (manual upload) or Option 2 (local upload)

### Issue: Installation script not found

**Cause**: Invalid or corrupted ZDM zip file

**Solution**: 
1. Delete file: `rm /u02/software/zdm*.zip`
2. Re-download from Oracle
3. Re-run playbook

### Issue: Service won't start

**Check**:
```bash
# As zdmuser
tail -f $ZDM_HOME/zdm/log/zdmservice.log
```

## Tags

Run specific parts of the role:

```bash
# Full installation
ansible-playbook playbook.yml --tags section-4.1

# Just installation (all)
ansible-playbook playbook.yml --tags install

# Only ZDM tasks
ansible-playbook playbook.yml --tags zdm

# Skip installation
ansible-playbook playbook.yml --skip-tags section-4.1
```

## Integration with Deployment Script

The deployment script (`deploy-zdm.sh`) automatically runs this role as part of the full deployment:

```bash
# Full deployment (includes ZDM installation)
./deploy-zdm.sh

# Only Ansible tasks (includes this role)
DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh
```

## Next Steps (Runbook Section 4.2+)

After ZDM installation completes:

1. **Configure SSH keys** (Section 4.2)
2. **Prepare source database host** (Section 4.3)
3. **Prepare target database host** (Section 4.4)
4. **Create migration response file** (Section 5.1)

See: `/u02/logs/zdm_installation_summary.txt` for complete next steps.

## Author

CSU Migration Factory Team

## Version

1.0 - Initial implementation of Section 4.1
