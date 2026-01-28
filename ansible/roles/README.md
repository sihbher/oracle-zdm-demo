# Ansible Roles Structure

This directory contains Ansible roles for Oracle ZDM deployment following best practices.

## Structure

```
ansible/
├── playbook.yml              # Main playbook (orchestrator)
├── playbook.yml.backup       # Original monolithic playbook (backup)
├── ansible.cfg               # Ansible configuration
├── inventory.ini             # Auto-generated inventory
├── README.md                 # General documentation
└── roles/
    ├── system_setup/         # Base system configuration role
    │   ├── defaults/
    │   │   └── main.yml      # Default variables
    │   ├── tasks/
    │   │   └── main.yml      # System setup tasks
    │   ├── vars/
    │   │   └── main.yml      # Role-specific variables
    │   ├── templates/        # Jinja2 templates (if needed)
    │   └── handlers/         # Handlers (if needed)
    │
    └── zdm_install/          # ZDM installation role
        ├── defaults/
        │   └── main.yml      # Default variables
        ├── tasks/
        │   └── main.yml      # ZDM installation tasks
        ├── vars/
        │   └── main.yml      # Role-specific variables
        ├── templates/        # Response files, configs
        ├── files/            # Static files
        └── handlers/         # Service handlers

```

## Roles

### system_setup
Handles base system configuration:
- OS validation
- Package installation
- Data disk configuration (partition, format, mount)
- Directory structure creation
- Firewall configuration
- SELinux configuration
- System limits
- Helper scripts

**Tags**: `system`, `base`

**Usage**:
```bash
# Run only system setup
ansible-playbook playbook.yml --tags system
```

### zdm_install
Handles Oracle ZDM installation and configuration:
- Oracle user creation
- ZDM software extraction
- Silent installation
- Service configuration
- Post-installation validation

**Tags**: `zdm`, `install`

**Status**: 🚧 To be implemented

**Usage**:
```bash
# Run only ZDM installation (when implemented)
ansible-playbook playbook.yml --tags zdm

# Skip ZDM installation
ansible-playbook playbook.yml --skip-tags zdm
```

## Running the Playbook

### Full deployment
```bash
ansible-playbook playbook.yml
```

### System setup only
```bash
ansible-playbook playbook.yml --tags system
```

### Skip specific role
```bash
ansible-playbook playbook.yml --skip-tags zdm
```

## Variables

### Playbook-level variables
Defined in `playbook.yml`:
- `data_disk_device`: Data disk device path
- `zdm_mount_point`: ZDM mount point
- `admin_user`: Admin username
- `log_file`: Log file path

### Role-specific variables
Each role has its own variables in:
- `roles/<role>/defaults/main.yml` - Can be overridden
- `roles/<role>/vars/main.yml` - Higher precedence

### Override variables
```bash
# Via command line
ansible-playbook playbook.yml -e "data_disk_device=/dev/sdd"

# Via inventory
[zdm_hosts:vars]
data_disk_device=/dev/sdd
```

## Benefits of Roles Approach

1. **Modularity**: Each role is self-contained and reusable
2. **Maintainability**: Easier to understand and modify
3. **Testability**: Roles can be tested independently
4. **Reusability**: Roles can be shared across projects
5. **Organization**: Clear separation of concerns
6. **Scalability**: Easy to add new functionality

## Migration from Monolithic Playbook

The original monolithic playbook (416 lines) has been reorganized:

- **Before**: Single `playbook.yml` with all tasks
- **After**: 
  - Slim `playbook.yml` (orchestrator)
  - `system_setup` role (system configuration)
  - `zdm_install` role (ZDM installation)

The original playbook is preserved as `playbook.yml.backup`.

## Similar to OnPremSetup Project

This structure follows the same pattern as the OnPremSetup project:

```
OnPremSetup/ansible/bootstrap/oracle/
├── playbook.yml
└── roles/
    ├── common/
    ├── grid/
    ├── oracle19c/
    └── dbca/
```

Our structure:
```
zdm-deployment/ansible/
├── playbook.yml
└── roles/
    ├── system_setup/
    └── zdm_install/
```

## Next Steps

1. ✅ Create roles structure
2. ✅ Move system setup tasks to `system_setup` role
3. ✅ Create skeleton for `zdm_install` role
4. 🚧 Implement ZDM installation logic
5. 🚧 Add response file templates
6. 🚧 Test end-to-end deployment

## Testing

```bash
# Validate syntax
ansible-playbook playbook.yml --syntax-check

# Dry run
ansible-playbook playbook.yml --check

# Run with increased verbosity
ansible-playbook playbook.yml -vvv

# List all tasks
ansible-playbook playbook.yml --list-tasks

# List all tags
ansible-playbook playbook.yml --list-tags
```
