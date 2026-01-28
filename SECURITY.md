# Security Policy

## 🔒 Security Best Practices

### ⚠️ NEVER Commit These Files

The following files contain sensitive information and should **NEVER** be committed to git:

- `temp_ssh_key` / `temp_ssh_key.pub` - SSH private/public keys
- `terraform/*.tfstate` - Terraform state (contains IPs, resource IDs, passwords)
- `terraform/terraform.tfvars` - Real configuration values
- `ansible/inventory.ini` - Real IP addresses and connection info
- `.env` - Environment variables with sensitive data

### ✅ Safe to Commit

- `*.example` files - Templates with placeholder values
- `.gitignore` - Ensures sensitive files aren't accidentally committed
- Documentation with sanitized examples

### 🛡️ Production Security Checklist

Before deploying to production:

1. **Network Security**:
   - ✅ Change `allowed_ssh_sources` from `0.0.0.0/0` to your specific IP/CIDR
   - ✅ Use Azure Bastion instead of public IPs when possible
   - ✅ Enable NSG flow logs for monitoring
   - ✅ Implement JIT (Just-In-Time) VM access

2. **Identity & Access**:
   - ✅ Use Azure Managed Identities for service authentication
   - ✅ Never hardcode credentials in scripts or configs
   - ✅ Rotate SSH keys every 90 days minimum
   - ✅ Enable Azure RBAC with least privilege

3. **Data Protection**:
   - ✅ Enable Azure Disk Encryption on all VMs
   - ✅ Use Azure Key Vault for secrets management
   - ✅ Enable backup for critical VMs and data
   - ✅ Implement encryption in transit (TLS/SSL)

4. **Monitoring & Compliance**:
   - ✅ Enable Azure Security Center
   - ✅ Configure alerts for security events
   - ✅ Enable Azure Monitor and Log Analytics
   - ✅ Audit all administrative access

### 📧 Reporting Security Issues

If you discover a security vulnerability, please email:
- **DO NOT** create a public GitHub issue
- Send to: [your-security-email@example.com]
- Include: Description, steps to reproduce, potential impact

We will respond within 48 hours and work with you to address the issue.

### 🔄 Security Updates

- Check for updates regularly: `git pull origin main`
- Review Terraform provider updates for security patches
- Monitor Oracle ZDM release notes for security advisories
- Keep Ansible and dependencies updated

### 📚 Additional Resources

- [Azure Security Best Practices](https://docs.microsoft.com/azure/security/)
- [Terraform Security Checklist](https://www.terraform.io/docs/cloud/guides/security.html)
- [Oracle ZDM Security Guide](https://docs.oracle.com/en/database/oracle/zero-downtime-migration/)
