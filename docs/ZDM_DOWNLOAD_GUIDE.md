# Oracle ZDM Software Download Guide

## Overview

This guide explains how to download Oracle Zero Downtime Migration (ZDM) software and make it available for your ZDM Service Host VM deployment.

## Prerequisites

- Oracle Account (OTN account or Oracle Support account)
- Access to Oracle Software Delivery Cloud or My Oracle Support
- Network connectivity to Oracle download servers
- Sufficient disk space (~500 MB for ZDM software)

---

## Method 1: Direct Download from Oracle Website (Recommended)

### Step 1: Access Oracle ZDM Downloads Page

Visit the official Oracle ZDM downloads page:
```
https://www.oracle.com/database/technologies/rac/zdm-downloads.html
```

### Step 2: Accept License Agreement

1. Read the Oracle Technology Network License Agreement
2. Check the box "I accept the Oracle Technology Network License Agreement"

### Step 3: Download ZDM Software

1. **Select version**: Latest is typically recommended (21.5.2 as of Jan 2026)
2. **Download the ZIP file**: 
   - File format: `zdm21.5.2.zip` or similar
   - Size: ~400-500 MB
   - Checksum: Verify MD5/SHA256 if provided

3. **Save location**: Save to a local directory on your control plane
   ```bash
   # Example download location
   ~/Downloads/zdm21.5.2.zip
   ```

### Step 4: Verify Download

```bash
# Check file size (should be ~400-500 MB)
ls -lh ~/Downloads/zdm21.5.2.zip

# Verify checksum if provided by Oracle
md5sum ~/Downloads/zdm21.5.2.zip
# Or
sha256sum ~/Downloads/zdm21.5.2.zip
```

---

## Method 2: Download via wget/curl (If Direct Link Available)

If you have the direct download URL (from Oracle Support or previous downloads):

```bash
# Using wget (Linux/macOS with wget installed)
wget --user=your-oracle-email@example.com \
     --ask-password \
     "https://download.oracle.com/path/to/zdm21.5.2.zip" \
     -O ~/Downloads/zdm21.5.2.zip

# Using curl (macOS/Linux)
curl -u your-oracle-email@example.com \
     -o ~/Downloads/zdm21.5.2.zip \
     "https://download.oracle.com/path/to/zdm21.5.2.zip"
```

**Note**: Oracle often requires interactive authentication, so direct URLs may not work without cookies.

---

## Method 3: Download from My Oracle Support (MOS)

If you have Oracle Support access:

### Step 1: Login to My Oracle Support

Visit: https://support.oracle.com

### Step 2: Navigate to Patches & Updates

1. Click **Patches & Updates** tab
2. Search for: **"Zero Downtime Migration"** or patch number **30080097**

### Step 3: Select Correct Platform

1. Platform: **Linux x86-64**
2. Release: **21.5** (or your desired version)
3. Download the ZIP file

---

## Making ZDM Available for Deployment

Once you've downloaded the ZDM software, you have two options to make it available for the VM:

### Option A: Place in Project Directory (Automated Upload)

This is the **recommended** approach for automated deployments:

```bash
# 1. Create software directory in your project
mkdir -p /Users/gerardoreyes/Repos/TechConnect26/zdm-delpoyment/software

# 2. Copy ZDM zip to project directory
cp ~/Downloads/zdm21.5.2.zip \
   /Users/gerardoreyes/Repos/TechConnect26/zdm-delpoyment/software/

# 3. Verify file is in place
ls -lh /Users/gerardoreyes/Repos/TechConnect26/zdm-delpoyment/software/
```

The deployment script will automatically detect and upload this file during deployment.

### Option B: Manual Upload to VM (After Deployment)

If the VM is already deployed, manually upload the ZDM software:

```bash
# 1. Get VM IP from Terraform outputs
cd terraform
VM_IP=$(terraform output -raw vm_public_ip)
SSH_KEY="../temp_ssh_key"

# 2. Upload ZDM software to VM
scp -i $SSH_KEY \
    ~/Downloads/zdm21.5.2.zip \
    zdmadmin@$VM_IP:/u02/software/

# 3. Verify upload
ssh -i $SSH_KEY zdmadmin@$VM_IP "ls -lh /u02/software/"

# 4. Re-run deployment to install
cd ..
./deploy-zdm.sh
```

---

## Deployment Integration

### Automated Detection

The deployment script (`deploy-zdm.sh`) automatically:

1. **Checks for ZDM software** in these locations (in order):
   ```
   ./software/zdm*.zip
   /u02/software/zdm*.zip (on VM)
   ```

2. **Uploads if needed**: If found locally but not on VM, uploads automatically

3. **Installs ZDM**: Ansible role `zdm_install` extracts and configures

### Manual Trigger

If you've added ZDM software after initial deployment:

```bash
# Re-run full deployment (will skip completed steps)
./deploy-zdm.sh

# Or run only ZDM installation step
./deploy-zdm.sh --tags zdm_install

# Or run from Ansible step 5
./deploy-zdm.sh --from-step step5
```

---

## Troubleshooting

### Issue: Download Requires Oracle Account

**Solution**: 
- Create free Oracle account at: https://profile.oracle.com/myprofile/account/create-account.jspx
- Or use Oracle Support credentials if you have a support contract

### Issue: File Corrupted During Download

**Solution**:
```bash
# Verify file integrity
unzip -t ~/Downloads/zdm21.5.2.zip

# If corrupted, re-download
rm ~/Downloads/zdm21.5.2.zip
# Re-download from Oracle website
```

### Issue: Cannot Find ZDM on Oracle Website

**Solution**:
- Search for "Zero Downtime Migration" in Oracle search
- Or use direct link: https://www.oracle.com/database/technologies/rac/zdm-downloads.html
- Alternative: Check My Oracle Support (MOS) for patch downloads

### Issue: Upload to VM Fails

**Solution**:
```bash
# Check VM connectivity
ping $VM_IP

# Check SSH access
ssh -i $SSH_KEY zdmadmin@$VM_IP "echo OK"

# Check disk space on VM
ssh -i $SSH_KEY zdmadmin@$VM_IP "df -h /u02"

# Ensure directory exists
ssh -i $SSH_KEY zdmadmin@$VM_IP "sudo mkdir -p /u02/software && sudo chown zdmadmin:zdmadmin /u02/software"
```

---

## Version Compatibility

| ZDM Version | Oracle DB Version | Target Platform |
|-------------|-------------------|-----------------|
| 21.5.2      | 11.2.0.4 - 19c   | OCI, OD@A       |
| 21.4        | 11.2.0.4 - 19c   | OCI, OD@A       |
| 21.3        | 11.2.0.4 - 19c   | OCI             |

**Recommendation**: Use ZDM 21.5.2 or later for Oracle Database@Azure migrations.

---

## Additional Resources

### Official Documentation
- [ZDM Documentation](https://docs.oracle.com/en/database/oracle/zero-downtime-migration/)
- [ZDM Downloads](https://www.oracle.com/database/technologies/rac/zdm-downloads.html)
- [ZDM Release Notes](https://docs.oracle.com/en/database/oracle/zero-downtime-migration/21.5/release-notes.html)

### Support
- **My Oracle Support**: Patch 30080097
- **Community Forums**: https://community.oracle.com/tech/apps-infra/categories/zero-downtime-migration

---

## Quick Reference

```bash
# Complete workflow from download to deployment

# 1. Download ZDM from Oracle website
# (Manual step - visit Oracle website)

# 2. Place in project directory
mkdir -p ./software
cp ~/Downloads/zdm21.5.2.zip ./software/

# 3. Deploy infrastructure and ZDM
./deploy-zdm.sh

# 4. Verify installation
./utils/check-zdm-software.sh
```

---

**Last Updated**: January 28, 2026  
**ZDM Version Referenced**: 21.5.2  
**Target Platform**: Oracle Database@Azure (OD@A)
