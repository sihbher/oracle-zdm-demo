# ZDM Deployment Scripts

Modular scripts for automated deployment of Oracle ZDM Service Host on Azure.

## 📁 Structure

```
zdm-deployment/              # Project root
├── deploy-zdm.sh            # ← Master script (main entry point)
├── terraform/               # Infrastructure as code
├── ansible/                 # Automated configuration
└── deploy/                  # Modular libraries
    └── lib/
        ├── common.sh        # Common functions (helpers, colors, env)
        ├── azure.sh         # Azure validation and JIT access
        ├── terraform.sh     # Terraform operations
        └── ansible.sh       # Ansible configuration and execution
```

## 🚀 Usage

### From project root

```bash
# Deploy complete infrastructure (Terraform + Ansible)
./deploy-zdm.sh

# Validate configuration without deploying
./deploy-zdm.sh --validate

# Destroy infrastructure
./deploy-zdm.sh --destroy

# Show help
./deploy-zdm.sh --help
```

### Deployment Modes

Configure the mode in your `.env` file:

```bash
# FRESH mode: Clean state, deploy infrastructure + Ansible (default)
DEPLOYMENT_MODE=fresh

# ANSIBLE-ONLY mode: Reuse existing VM, only run Ansible
DEPLOYMENT_MODE=ansible-only

# TERRAFORM-ONLY mode: Only deploy infrastructure, skip Ansible
DEPLOYMENT_MODE=terraform-only
```

## 📚 Modules

### `lib/common.sh`
Shared functions across all modules:
- 🎨 **Print Functions**: Helpers for formatted output (success, error, warning, info)
- ⚙️ **Environment Loading**: Loads and validates variables from `.env`
- ✅ **Prerequisites Check**: Validates Azure CLI, Terraform, Python, etc.
- 🔑 **SSH Key Validation**: Validates RSA SSH keys for Azure
- 🔀 **Deployment Mode Handler**: Manages different deployment modes

### `lib/azure.sh`
Azure-specific operations:
- 🔍 **Resource Validation**: Validates existing Resource Group and VNet
- 🔒 **JIT Access**: Validates JIT policies and requests temporary access
- 🌐 **Network Validation**: Verifies network configuration

### `lib/terraform.sh`
Infrastructure management with Terraform:
- 🏗️ **Terraform Init**: Backend initialization
- ✔️ **Terraform Validate**: Configuration validation
- 📋 **Terraform Plan**: Deployment plan generation
- 🚀 **Terraform Apply**: Apply changes
- 📊 **Terraform Output**: Output visualization
- 💥 **Terraform Destroy**: Resource destruction
- 🔄 **Deployment Workflows**: Complete predefined workflows

### `lib/ansible.sh`
Automated configuration with Ansible:
- 🐍 **Virtual Environment**: Python venv setup with Ansible 2.15
- 📝 **Inventory Generation**: Automatic inventory generation from Terraform outputs
- ⏳ **SSH Wait**: Waits for SSH to become available
- ▶️ **Playbook Execution**: Main playbook execution
- 📦 **ZDM Details**: ZDM installation details retrieval
- 📊 **Deployment Summary**: Detailed deployment summary

## 🔄 Execution Flow

### FRESH Mode (default)
```
1. Load .env and validate prerequisites
2. Setup Ansible venv
3. Validate existing Azure resources
4. Validate SSH keys
5. Clean Terraform state
6. ┌─ TERRAFORM ─────────────┐
   │ - Init                   │
   │ - Validate               │
   │ - Plan                   │
   │ - Apply                  │
   │ - Output                 │
   └─────────────────────────┘
7. ┌─ JIT ACCESS ────────────┐
   │ - Validate JIT policy    │
   │ - Request access         │
   └─────────────────────────┘
8. ┌─ ANSIBLE ───────────────┐
   │ - Generate inventory     │
   │ - Wait for SSH           │
   │ - Execute playbook       │
   └─────────────────────────┘
9. Show detailed summary
```

### ANSIBLE-ONLY Mode
```
1. Load .env and validate prerequisites
2. Setup Ansible venv
3. Validate SSH keys
4. ┌─ JIT ACCESS ────────────┐
   │ - Validate JIT policy    │
   │ - Request access         │
   └─────────────────────────┘
5. ┌─ ANSIBLE ───────────────┐
   │ - Generate inventory     │
   │ - Wait for SSH           │
   │ - Execute playbook       │
   └─────────────────────────┘
6. Show detailed summary
```

### TERRAFORM-ONLY Mode
```
1. Load .env and validate prerequisites
2. Validate existing Azure resources
3. Validate SSH keys
4. ┌─ TERRAFORM ─────────────┐
   │ - Init                   │
   │ - Validate               │
   │ - Plan                   │
   │ - Apply                  │
   │ - Output                 │
   └─────────────────────────┘
5. Show basic information
```

## 🛠️ Modular Architecture Advantages

### ✅ Maintainability
- Code organized by responsibility
- Easy location of specific functions
- Isolated changes without affecting other modules

### ✅ Reusability
- Functions can be reused in other scripts
- Independent libraries
- Easy extension with new modules

### ✅ Testability
- Each module can be tested independently
- Clearly defined and documented functions
- Easy dependency mocking

### ✅ Scalability
- Add new functionality without modifying the core
- Clear structure for new contributors
- Separation of concerns (Terraform vs Ansible vs Azure)

## 📝 Adding New Functionality

### Create a new module
```bash
# 1. Create file in lib/
touch deploy/lib/my_module.sh

# 2. Add functions
cat > deploy/lib/my_module.sh << 'EOF'
#!/bin/bash
my_function() {
    print_info "Doing something..."
    # Your code here
}
EOF

# 3. Import in deploy-zdm.sh
# Add after other imports:
# source "${DEPLOY_DIR}/lib/my_module.sh"
```

### Extend existing modules
1. Open the corresponding module in `lib/`
2. Add your function following the existing style
3. Document the function's purpose
4. Use `print_*` functions for consistent output

## 🔒 Requirements

- **Azure CLI**: Azure authentication
- **Terraform**: >= 1.0.0
- **Python 3**: For Ansible (preferably 3.13)
- **jq**: JSON processing (optional but recommended)
- **ssh-keygen**: RSA SSH key generation

## 📖 Additional Documentation

- See `.env.example` for required environment variables
- See `../terraform/README.md` for infrastructure details
- See `../ansible/README.md` for Ansible configuration
- See `../ZDM_Runbook_Comments.md` for operational guide

## 🤝 Contributing

When adding new functionality:
1. Maintain separation of responsibilities
2. Use `print_*` functions for consistent output
3. Document new functions with comments
4. Update this README if you add new modules
5. Ensure relative paths work from any location

## 🐛 Troubleshooting

### Script not executable
```bash
chmod +x deploy-zdm.sh
```

### Error "module not found"
Make sure to run from project root:
```bash
cd /path/to/zdm-deployment
./deploy-zdm.sh
```

### Path conflicts
Paths are relative to `SCRIPT_DIR` (project root):
- `TERRAFORM_DIR` → `terraform`
- `ANSIBLE_DIR` → `ansible`
- `DEPLOY_DIR` → `deploy`
