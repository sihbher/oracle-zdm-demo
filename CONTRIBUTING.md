# Contributing to Oracle ZDM Demo

Thank you for your interest in contributing to this project! 🎉

## 🚀 Getting Started

1. **Fork the repository**
2. **Clone your fork**: `git clone https://github.com/YOUR_USERNAME/oracle-zdm-demo.git`
3. **Create a branch**: `git checkout -b feature/amazing-feature`
4. **Make your changes**
5. **Test thoroughly**
6. **Commit**: `git commit -m 'Add amazing feature'`
7. **Push**: `git push origin feature/amazing-feature`
8. **Open a Pull Request**

## 📋 Contribution Guidelines

### Code Style

- **Bash scripts**: Follow [Google Shell Style Guide](https://google.github.io/styleguide/shellguide.html)
- **Terraform**: Run `terraform fmt` before committing
- **Ansible**: Use YAML linting (`yamllint`)
- **Comments**: Write comments in English for international collaboration
- **Documentation**: Update README.md for new features

### Testing Requirements

Before submitting a PR:

```bash
# 1. Terraform validation
cd terraform
terraform init
terraform validate
terraform fmt -check -recursive

# 2. Ansible syntax check
cd ../ansible
ansible-playbook playbook.yml --syntax-check
yamllint .

# 3. Shell script linting
shellcheck deploy-zdm.sh
shellcheck prepare-migration-db-*.sh
shellcheck scripts/*.sh

# 4. Test in a clean environment
DEPLOYMENT_MODE=fresh ./deploy-zdm.sh
```

### Security Requirements

⚠️ **CRITICAL**: Never commit sensitive data

- **Check before commit**: `git status` and review changes
- **Use .gitignore**: Ensure it's up to date
- **Sanitize examples**: Replace real IPs with placeholders (e.g., `203.0.113.x`)
- **Read SECURITY.md**: Follow all security best practices

### Commit Message Format

Use conventional commits:

```
feat: add support for RAC databases
fix: correct SSH key permissions check
docs: update installation guide
chore: update dependencies
refactor: simplify Terraform module structure
```

### Pull Request Process

1. **Description**: Clearly describe what your PR does and why
2. **Testing**: Include test results and screenshots if applicable
3. **Documentation**: Update docs if you change functionality
4. **Review**: Address all review comments
5. **Squash**: Keep commit history clean

### What to Contribute

We welcome contributions for:

- 🐛 **Bug fixes**
- ✨ **New features** (e.g., support for different Oracle versions)
- 📚 **Documentation improvements**
- 🧪 **Test coverage**
- 🎨 **Code quality improvements**
- 🌍 **Translations** (especially for error messages)

### Areas We Need Help

- Multi-region deployment support
- Integration with Azure DevOps Pipelines
- Automated testing framework
- Performance optimization for large databases
- Additional migration scenarios (RAC to RAC, etc.)

## 💬 Questions?

- **General questions**: Open a GitHub Discussion
- **Bugs**: Open an Issue with reproduction steps
- **Security**: Email [your-security-email@example.com] (do not open public issue)

## 📜 Code of Conduct

Be respectful, professional, and constructive. We're all here to learn and improve.

Thank you for contributing! 🙏
