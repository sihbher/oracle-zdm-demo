# ZDM SSH Key Setup Role

## Overview

Implements **Section 4.2: Additional Configuration - SSH Key** from the Oracle ZDM Runbook.

## Purpose

Ensures SSH keys are properly configured for Oracle Zero Downtime Migration (ZDM) automation:

- ✅ Validates keys are in RSA format (not ECDSA or ED25519)
- ✅ Ensures keys are in PEM format (not OpenSSH format)
- ✅ Generates 4096-bit RSA keys with no passphrase
- ✅ Sets correct permissions (600 private, 644 public)
- ✅ Creates backups before modifying existing keys
- ✅ Validates keys can be loaded by SSH

## Why This Is Critical

**ZDM Requirements:**
- ZDM only supports RSA keys in PEM format
- Keys must NOT have a passphrase for automated operations
- Incorrect key format causes authentication failures during migration

**Common Issues This Prevents:**
- Bug 33456789: ZDM 21.1 fails with OpenSSH format keys from RHEL 8/9
- SSH authentication failures during database migration
- Manual intervention needed during automated workflows

## Usage

### Run as Part of Full Deployment

```bash
./deploy-zdm.sh
```

### Run Only SSH Key Setup

```bash
DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh --tags step6
```

### Run From Specific Step

```bash
./deploy-zdm.sh --from-step step6
```

## What It Does

### 1. Validates Existing Keys
- Checks if SSH keys exist
- Validates key format (must be RSA PEM)
- Reads key header to confirm format
- Gets key fingerprint and type information

### 2. Backs Up Existing Keys
- Creates backup directory if needed
- Backs up existing keys with timestamp
- Only backs up if keys will be modified

### 3. Generates New Keys
- Generates 4096-bit RSA keys in PEM format
- Sets no passphrase (required for automation)
- Adds descriptive comment with date

### 4. Sets Permissions
- `.ssh` directory: 700
- Private key: 600
- Public key: 644

### 5. Validates Setup
- Confirms key format is RSA PEM
- Tests that key can be loaded
- Generates fingerprint for verification

### 6. Creates Documentation
- Generates `KEY_INFO.txt` with:
  - Public key for distribution
  - Deployment instructions
  - Security notes
  - Backup location

## Output Files

```
/home/zdmuser/.ssh/
├── id_rsa              # Private key (600)
├── id_rsa.pub          # Public key (644)
├── KEY_INFO.txt        # Documentation (644)
└── backup/             # Backup directory
    ├── id_rsa.backup_YYYYMMDDTHHMMSS
    └── id_rsa.pub.backup_YYYYMMDDTHHMMSS
```

## Next Steps After Execution

1. **Deploy Public Key to Source Database Hosts:**
   ```bash
   ssh-copy-id -i /home/zdmuser/.ssh/id_rsa.pub onpuser@sourcehost
   ```

2. **Deploy Public Key to Target Database Hosts:**
   ```bash
   ssh-copy-id -i /home/zdmuser/.ssh/id_rsa.pub opc@targethost
   ```

3. **Verify Connectivity:**
   ```bash
   ssh -i /home/zdmuser/.ssh/id_rsa onpuser@sourcehost
   ssh -i /home/zdmuser/.ssh/id_rsa opc@targethost
   ```

## Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `zdm_ssh_key_path` | `/home/zdmuser/.ssh/id_rsa` | SSH key location |
| `zdm_ssh_key_type` | `rsa` | Key type (must be RSA) |
| `zdm_ssh_key_bits` | `4096` | Key size in bits |
| `zdm_ssh_key_format` | `PEM` | Key format (PEM required) |
| `zdm_ssh_key_passphrase` | `""` | Empty (no passphrase) |
| `zdm_ssh_backup_enabled` | `true` | Create backups |

## Validation

After running, verify:

```bash
# On ZDM host as zdmuser
cat ~/.ssh/KEY_INFO.txt

# Check key format
head -n1 ~/.ssh/id_rsa
# Should show: -----BEGIN RSA PRIVATE KEY-----

# Check key type
ssh-keygen -lf ~/.ssh/id_rsa
# Should show: 4096 SHA256:... ZDM Service Key ... (RSA)

# Test key loads
ssh-keygen -y -f ~/.ssh/id_rsa > /dev/null
# Should complete without errors
```

## Troubleshooting

### Key Format Still Incorrect
```bash
# Check current format
head -n1 ~/.ssh/id_rsa

# If shows "BEGIN OPENSSH PRIVATE KEY", regenerate:
DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh --tags step6
```

### Permission Errors
```bash
# Fix permissions manually
chmod 700 ~/.ssh
chmod 600 ~/.ssh/id_rsa
chmod 644 ~/.ssh/id_rsa.pub
```

### Restore from Backup
```bash
cd ~/.ssh/backup
ls -lt  # Find most recent backup
cp id_rsa.backup_YYYYMMDDTHHMMSS ~/.ssh/id_rsa
cp id_rsa.pub.backup_YYYYMMDDTHHMMSS ~/.ssh/id_rsa.pub
```

## Security Best Practices

- ✅ Keys have NO passphrase (required for ZDM automation)
- ✅ Private key is 600 (owner read/write only)
- ✅ Backed up before modifications
- ✅ 4096-bit RSA for strong encryption
- ⚠️ Rotate keys every 90 days
- ⚠️ Never commit keys to version control
- ⚠️ Use different keys for different environments

## References

- Oracle ZDM Runbook Section 4.2
- Bug 33456789: OpenSSH format compatibility
- SSH Best Practices for ZDM
