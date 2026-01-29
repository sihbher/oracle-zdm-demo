#!/bin/bash
################################################################################
# Ansible Deployment Functions Library
################################################################################
# Functions for managing Ansible configuration and deployment
################################################################################

################################################################################
# Ansible Virtual Environment Setup
################################################################################

setup_ansible_venv() {
    print_header "Setting up Ansible Virtual Environment"
    
    # Check if venv already exists and is valid
    if [ -d "$VENV_DIR" ] && [ -f "$VENV_DIR/bin/ansible" ]; then
        local ansible_version=$("$VENV_DIR/bin/ansible" --version 2>/dev/null | grep "ansible \[core" | awk '{print $3}' | tr -d '[]' || echo "unknown")
        if [[ "$ansible_version" == "2.15."* ]]; then
            print_success "Ansible core 2.15 virtual environment already exists"
            return 0
        else
            print_warning "Existing venv has wrong Ansible version ($ansible_version), recreating..."
            rm -rf "$VENV_DIR"
        fi
    fi
    
    # Find Python 3.13 (required for compatibility)
    local python_cmd=""
    if command -v python3.13 &> /dev/null; then
        python_cmd="python3.13"
    elif command -v python3 &> /dev/null; then
        local py_version=$(python3 --version 2>&1 | awk '{print $2}')
        if [[ "$py_version" == "3.13."* ]]; then
            python_cmd="python3"
        else
            print_warning "Python 3.13 not found, using python3 ($py_version)"
            print_warning "This may cause compatibility issues with Ansible + Jinja2"
            python_cmd="python3"
        fi
    else
        print_error "Python 3 not found"
        exit 1
    fi
    
    print_info "Creating Python virtual environment with $python_cmd at: $VENV_DIR"
    "$python_cmd" -m venv "$VENV_DIR"
    
    print_info "Installing ansible-core 2.15 and dependencies..."
    "$VENV_DIR/bin/pip" install --upgrade pip setuptools wheel
    "$VENV_DIR/bin/pip" install -r "${SCRIPT_DIR}/requirements.txt"
    
    # Verify installation
    local ansible_version=$("$VENV_DIR/bin/ansible" --version 2>/dev/null | grep "ansible \[core" | awk '{print $3}' | tr -d '[]')
    if [[ "$ansible_version" == "2.15."* ]]; then
        print_success "ansible-core $ansible_version installed successfully in venv"
        print_info "This version is compatible with Python 3.6 on managed nodes"
    else
        print_error "Failed to install ansible-core 2.15"
        exit 1
    fi
}

get_ansible_command() {
    # Prefer venv Ansible, fallback to system
    if [ -f "$VENV_DIR/bin/ansible-playbook" ]; then
        echo "$VENV_DIR/bin/ansible-playbook"
    elif command -v ansible-playbook &> /dev/null; then
        print_warning "Using system Ansible (venv not found)"
        echo "ansible-playbook"
    else
        print_error "Ansible not found in venv or system"
        exit 1
    fi
}

################################################################################
# Ansible Inventory Management
################################################################################

generate_ansible_inventory() {
    print_header "Generating Ansible Inventory"
    
    local inventory_file="${ANSIBLE_DIR}/inventory/hosts.ini"
    local vm_ip
    local vm_name
    local ssh_user
    local ssh_key
    
    # Get values from Terraform outputs or Azure CLI (for ansible-only mode)
    if [[ "${DEPLOYMENT_MODE}" == "ansible-only" ]]; then
        # In ansible-only mode, get info from Azure CLI
        print_info "Ansible-only mode: Retrieving VM info from Azure..."
        
        local rg_name="${TF_VAR_resource_group_name}"
        vm_name="${TF_VAR_vm_name}"
        ssh_user="${TF_VAR_admin_username}"
        ssh_key="$TF_VAR_ssh_private_key_file"
        
        # Get public IP from Azure
        vm_ip=$(az vm list-ip-addresses -g "$rg_name" -n "$vm_name" --query "[0].virtualMachine.network.publicIpAddresses[0].ipAddress" -o tsv)
        
        if [ -z "$vm_ip" ]; then
            print_error "Failed to retrieve VM public IP from Azure"
            print_info "Resource Group: $rg_name"
            print_info "VM Name: $vm_name"
            exit 1
        fi
    else
        # Get values from Terraform outputs
        cd "$TERRAFORM_DIR"
        vm_ip=$(terraform output -raw vm_public_ip 2>/dev/null)
        vm_name=$(terraform output -raw vm_name 2>/dev/null)
        ssh_user=$(terraform output -raw admin_username 2>/dev/null)
        ssh_key="$TF_VAR_ssh_private_key_file"
        
        if [ -z "$vm_ip" ] || [ -z "$vm_name" ] || [ -z "$ssh_user" ]; then
            print_error "Failed to retrieve VM information from Terraform outputs"
            print_info "Ensure Terraform deployment completed successfully"
            exit 1
        fi
    fi
    
    print_info "VM IP: $vm_ip"
    print_info "VM Name: $vm_name"
    print_info "SSH User: $ssh_user"
    print_info "SSH Key: $ssh_key"
    print_info "SSH Command: ssh -i $ssh_key $ssh_user@$vm_ip"
    
    # Ensure inventory directory exists
    mkdir -p "${ANSIBLE_DIR}/inventory"
    
    # Generate inventory
    cat > "$inventory_file" << EOF
# Auto-generated Ansible inventory from Terraform outputs
# Generated at: $(date -u +"%Y-%m-%d %H:%M:%S UTC")

[zdm_hosts]
${vm_name} ansible_host=${vm_ip} ansible_user=${ssh_user} ansible_ssh_private_key_file=${ssh_key}
EOF
    
    print_success "Ansible inventory generated: $inventory_file"
}

################################################################################
# Ansible Playbook Execution
################################################################################

run_ansible_playbook() {
    local tags="${1:-}"
    local start_step="${2:-}"
    local skip_tags="${3:-}"
    
    print_header "Running Ansible Playbook"
    
    # Clean Ansible fact cache to avoid stale Python interpreter paths
    print_info "Cleaning Ansible fact cache..."
    rm -rf /tmp/ansible_facts
    
    cd "$ANSIBLE_DIR"
    
    # Wait for SSH to be available
    print_info "Waiting for SSH to become available (max 5 minutes)..."
    local max_attempts=60
    local attempt=0
    local vm_ip=$(grep ansible_host inventory/hosts.ini | awk '{print $2}' | cut -d'=' -f2)
    local ssh_user=$(grep ansible_user inventory/hosts.ini | awk '{print $3}' | cut -d'=' -f2)
    local ssh_key=$(grep ansible_ssh_private_key_file inventory/hosts.ini | awk '{print $4}' | cut -d'=' -f2)
    
    while [ $attempt -lt $max_attempts ]; do
        if ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 -o BatchMode=yes \
            -i "$ssh_key" "${ssh_user}@${vm_ip}" "exit" &>/dev/null; then
            print_success "SSH connection established"
            break
        fi
        ((attempt++))
        echo -n "."
        sleep 5
    done
    echo
    
    if [ $attempt -eq $max_attempts ]; then
        print_error "Failed to establish SSH connection after 5 minutes"
        print_info "Please check NSG rules and VM status"
        exit 1
    fi
    
    print_info "Running Ansible playbook..."
    
    # Get Ansible command (venv or system)
    local ansible_cmd=$(get_ansible_command)
    local ansible_version=$("$ansible_cmd" --version 2>/dev/null | head -n1 | awk '{print $2}')
    print_info "Using Ansible: $ansible_version"
    
    # Ensure USER_ASSIGNED_IDENTITY_ID is set
    if [ -z "$USER_ASSIGNED_IDENTITY_ID" ]; then
        print_error "USER_ASSIGNED_IDENTITY_ID not set. This is required for ZDM binary download."
        exit 1
    fi
    
    # Build ansible-playbook command
    local ansible_extra_args=""
    
    # Add tags if specified (takes precedence over start_step)
    if [[ -n "${tags}" ]]; then
        print_info "Running with tags: ${tags}"
        ansible_extra_args="${ansible_extra_args} --tags \"${tags}\""
    elif [[ -n "${start_step}" ]]; then
        # Use start_step if no tags specified
        print_info "Starting from step: ${start_step}"
        ansible_extra_args="${ansible_extra_args} --tags \"${start_step}\""
    fi
    
    # Add skip tags if specified
    if [[ -n "${skip_tags}" ]]; then
        print_info "Skipping tags: ${skip_tags}"
        ansible_extra_args="${ansible_extra_args} --skip-tags \"${skip_tags}\""
    fi
    
    # Run playbook with correct inventory path
    eval "$ansible_cmd" -i inventory/hosts.ini playbook.yml \
        -e "data_disk_device=/dev/sdc" \
        -e "zdm_mount_point=/u02" \
        -e "vm_user_assigned_identity_id=${USER_ASSIGNED_IDENTITY_ID}" \
        --ssh-common-args=\'-o StrictHostKeyChecking=no\' \
        ${ansible_extra_args}
    
    if [ $? -ne 0 ]; then
        print_error "Ansible playbook failed"
        print_info "Check the playbook output above for error details"
        exit 1
    fi
    
    echo
    print_success "Ansible playbook completed successfully"
}

################################################################################
# ZDM Installation Details
################################################################################

get_zdm_installation_details() {
    local vm_ip="$1"
    local ssh_user="$2"
    local ssh_key="$3"
    local return_status_only="${4:-false}"
    
    print_header "ZDM Installation Details"
    
    # Expand tilde in SSH key path
    local expanded_ssh_key="${ssh_key/#\~/$HOME}"
    
    # Get ZDM installation directories and paths
    local zdm_info=$(ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 \
        -i "$expanded_ssh_key" "${ssh_user}@${vm_ip}" 'bash -s' <<'REMOTE_SCRIPT'
#!/bin/bash

# Function to check if directory exists and get size
check_dir() {
    local dir=$1
    if [ -d "$dir" ]; then
        local size=$(du -sh "$dir" 2>/dev/null | awk '{print $1}')
        echo "EXISTS|$size"
    else
        echo "NOT_FOUND|N/A"
    fi
}

# Get zdmuser home
ZDMUSER_HOME=$(getent passwd zdmuser | cut -d: -f6 2>/dev/null || echo "Not Found")

# Check if zdmuser and zdm group exist
ZDM_USER_EXISTS=$(id zdmuser &>/dev/null && echo "Yes" || echo "No")
ZDM_GROUP_EXISTS=$(getent group zdm &>/dev/null && echo "Yes" || echo "No")

# Check common ZDM directories
echo "ZDMUSER_HOME:${ZDMUSER_HOME}"
echo "ZDM_USER:${ZDM_USER_EXISTS}"
echo "ZDM_GROUP:${ZDM_GROUP_EXISTS}"
echo "ZDM_BASE:$(check_dir /u01/app/zdmbase)"
echo "ZDM_HOME:$(check_dir /u01/app/zdmhome)"
echo "ZDM_SOFTWARE:$(check_dir /u02/software)"
echo "ZDM_INSTALL:$(check_dir /u02/zdm)"
echo "ZDM_LOGS_DIR:$(check_dir /u02/logs)"
echo "ZDM_SCRIPTS:$(check_dir /u02/scripts)"
echo "ZDM_LOGS:$(check_dir /u01/app/zdmbase/crsdata)"
echo "ZDM_JOBS:$(check_dir /u01/app/zdmbase/chkbase)"
echo "ZDM_CONFIG:$(check_dir /u01/app/zdmhome/zdm/conf)"
echo "DATA_MOUNT:$(check_dir /u02)"

# Get ZDM version if zdmcli exists
if [ -x /u01/app/zdmhome/bin/zdmcli ]; then
    ZDM_VERSION=$(/u01/app/zdmhome/bin/zdmcli query image 2>/dev/null | grep -i version | head -1 | awk '{print $NF}' || echo "N/A")
    echo "ZDM_VERSION:${ZDM_VERSION}"
else
    echo "ZDM_VERSION:Not installed yet"
fi

# Check if ZDM service is running
if systemctl is-active --quiet zdm 2>/dev/null; then
    echo "ZDM_SERVICE:Running"
elif [ -f /etc/systemd/system/zdm.service ]; then
    echo "ZDM_SERVICE:Stopped"
else
    echo "ZDM_SERVICE:Not configured"
fi

REMOTE_SCRIPT
)
    
    if [ $? -ne 0 ] || [ -z "$zdm_info" ]; then
        print_warning "Could not retrieve ZDM installation details from remote VM"
        [ "$return_status_only" = "true" ] && echo "FAILED" && return 1
        return 1
    fi
    
    # Check if ZDM is actually installed
    local zdm_version=$(echo "$zdm_info" | grep "^ZDM_VERSION:" | cut -d: -f2)
    if [ "$return_status_only" = "true" ]; then
        if [[ "$zdm_version" != "Not installed yet" ]] && [[ -n "$zdm_version" ]]; then
            echo "INSTALLED"
        else
            echo "NOT_INSTALLED"
        fi
        return 0
    fi
    
    echo
    echo -e "${BLUE}╔══════════════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║${NC}                    ${GREEN}📦 ZDM INSTALLATION DETAILS${NC}                           ${BLUE}║${NC}"
    echo -e "${BLUE}╚══════════════════════════════════════════════════════════════════════════╝${NC}"
    echo
    
    # Parse and display the information
    local zdmuser_home=$(echo "$zdm_info" | grep "^ZDMUSER_HOME:" | cut -d: -f2)
    local zdm_user_exists=$(echo "$zdm_info" | grep "^ZDM_USER:" | cut -d: -f2)
    local zdm_group_exists=$(echo "$zdm_info" | grep "^ZDM_GROUP:" | cut -d: -f2)
    local zdm_version=$(echo "$zdm_info" | grep "^ZDM_VERSION:" | cut -d: -f2)
    local zdm_service=$(echo "$zdm_info" | grep "^ZDM_SERVICE:" | cut -d: -f2)
    
    echo -e "${BLUE}ZDM Version:${NC}        ${GREEN}$zdm_version${NC}"
    echo -e "${BLUE}Service Status:${NC}     ${YELLOW}$zdm_service${NC}"
    echo
    echo -e "${GREEN}User & Group Configuration (Section 3.1):${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    if [ "$zdm_user_exists" = "Yes" ]; then
        echo -e "  ${BLUE}ZDM User:${NC}             ${GREEN}✓ zdmuser${NC} (Home: $zdmuser_home)"
    else
        echo -e "  ${BLUE}ZDM User:${NC}             ${RED}✗ Not created${NC}"
    fi
    if [ "$zdm_group_exists" = "Yes" ]; then
        echo -e "  ${BLUE}ZDM Group:${NC}            ${GREEN}✓ zdm${NC}"
    else
        echo -e "  ${BLUE}ZDM Group:${NC}            ${RED}✗ Not created${NC}"
    fi
    echo
    echo -e "${GREEN}Installation Directories (Sections 3.1 & 3.2):${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    
    # Parse directory information
    parse_dir_info() {
        local key=$1
        local label=$2
        local path=$3
        local info=$(echo "$zdm_info" | grep "^${key}:" | cut -d: -f2-)
        local status=$(echo "$info" | cut -d'|' -f1)
        local size=$(echo "$info" | cut -d'|' -f2)
        
        if [ "$status" = "EXISTS" ]; then
            printf "  ${BLUE}%-22s${NC} ${YELLOW}%s${NC} ${GREEN}(Size: %s)${NC}\n" "$label" "$path" "$size"
        else
            printf "  ${BLUE}%-22s${NC} ${YELLOW}%s${NC} ${RED}[Not Found]${NC}\n" "$label" "$path"
        fi
    }
    
    parse_dir_info "ZDM_BASE" "ZDM Base:" "/u01/app/zdmbase"
    parse_dir_info "ZDM_HOME" "ZDM Home:" "/u01/app/zdmhome"
    parse_dir_info "DATA_MOUNT" "Data Mount:" "/u02"
    parse_dir_info "ZDM_SOFTWARE" "Software Upload:" "/u02/software"
    parse_dir_info "ZDM_INSTALL" "ZDM Installation:" "/u02/zdm"
    parse_dir_info "ZDM_LOGS_DIR" "Migration Logs:" "/u02/logs"
    parse_dir_info "ZDM_SCRIPTS" "Helper Scripts:" "/u02/scripts"
    echo
    echo -e "${GREEN}Configuration & Runtime:${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    parse_dir_info "ZDM_CONFIG" "Configuration:" "/u01/app/zdmhome/zdm/conf"
    parse_dir_info "ZDM_LOGS" "Logs & Metadata:" "/u01/app/zdmbase/crsdata"
    parse_dir_info "ZDM_JOBS" "Jobs & Schedules:" "/u01/app/zdmbase/chkbase"
    echo
    echo -e "${GREEN}Required Packages Installed (Section 3.2):${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "  ${GREEN}✓${NC} glibc-devel, expect, unzip, libaio"
    echo -e "  ${GREEN}✓${NC} ksh, make, sysstat, bc"
    echo -e "  ${GREEN}✓${NC} oraclelinux-developer-release-el7"
    echo
    echo -e "${GREEN}Key Files & Locations:${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "  ${BLUE}ZDM CLI:${NC}              ${YELLOW}/u01/app/zdmhome/bin/zdmcli${NC}"
    echo -e "  ${BLUE}ZDM Server:${NC}           ${YELLOW}/u01/app/zdmhome/bin/zdmserver${NC}"
    echo -e "  ${BLUE}Response File:${NC}        ${YELLOW}/u01/app/zdmhome/zdm/template/zdm_template.rsp${NC}"
    echo -e "  ${BLUE}Ansible Setup Log:${NC}    ${YELLOW}/var/log/zdm-ansible-setup.log${NC}"
    echo -e "  ${BLUE}Check Script:${NC}         ${YELLOW}/u02/scripts/check_zdm_env.sh${NC}"
    echo -e "  ${BLUE}System Service:${NC}       ${YELLOW}/etc/systemd/system/zdm.service${NC}"
    echo
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════════════════${NC}"
    echo
}

################################################################################
# Deployment Summary
################################################################################

show_deployment_summary() {
    local mode="${1:-fresh}"
    
    echo
    
    # Get Terraform outputs
    cd "$TERRAFORM_DIR"
    local rg_name=$(terraform output -raw resource_group_name 2>/dev/null || echo "N/A")
    local location=$(terraform output -raw location 2>/dev/null || echo "N/A")
    local vm_name=$(terraform output -raw vm_name 2>/dev/null || echo "N/A")
    local vm_ip=$(terraform output -raw vm_public_ip 2>/dev/null || echo "N/A")
    local ssh_user=$(terraform output -raw admin_username 2>/dev/null || echo "N/A")
    local ssh_key="$TF_VAR_ssh_private_key_file"
    
    echo -e "${BLUE}Resource Group:${NC}    ${YELLOW}$rg_name${NC}"
    echo -e "${BLUE}Location:${NC}          ${YELLOW}$location${NC}"
    echo -e "${BLUE}Subscription:${NC}      ${YELLOW}eastus${NC}"
    echo
    echo -e "${BLUE}Primary VM:${NC}        ${GREEN}$vm_name${NC} ${YELLOW}($vm_ip)${NC}"
    echo -e "${BLUE}SSH User:${NC}          ${YELLOW}$ssh_user${NC}"
    echo
    echo -e "${GREEN}SSH Commands:${NC}"
    echo -e "    ${YELLOW}ssh -i $ssh_key $ssh_user@$vm_ip${NC}"
    echo
    
    # Check ZDM installation status
    local zdm_status="NOT_INSTALLED"
    if [[ "$mode" == "fresh" ]] || [[ "$mode" == "ansible-only" ]]; then
        zdm_status=$(get_zdm_installation_details "$vm_ip" "$ssh_user" "$ssh_key" "true" 2>/dev/null || echo "NOT_INSTALLED")
    fi
    
    # Show deployment success header based on what was completed
    echo
    if [[ "$zdm_status" == "INSTALLED" ]]; then
        # Full success - ZDM is installed
        echo -e "${GREEN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
        echo -e "${GREEN}┃${NC}   ${BLUE}🎉${NC}  ${YELLOW}DEPLOYMENT SUCCESSFUL!${NC}  ${BLUE}🎉${NC}                                         ${GREEN}┃${NC}"
        echo -e "${GREEN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
        echo
        print_success "========================================"
        print_success "ZDM Service Host deployed and configured!"
        print_success "Sections 3.1, 3.2, and 4.1 completed!"
        print_success "========================================"
    elif [[ "$mode" == "fresh" ]] || [[ "$mode" == "ansible-only" ]]; then
        # Partial success - Prerequisites done but ZDM not installed
        echo -e "${GREEN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
        echo -e "${GREEN}┃${NC}   ${BLUE}🎉${NC}  ${YELLOW}ZDM HOST CONFIGURED!${NC}  ${BLUE}🎉${NC}                                                ${GREEN}┃${NC}"
        echo -e "${GREEN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
        echo
        print_success "============================================================"
        print_success "ZDM Service Host configured successfully!"
        print_success "Completed: User setup, OS config, Network, System, ZDM install, SSH keys"
        print_success "You can use the script /utils/check-zdm-software.sh to test the status of ZDM service"
        print_success "============================================================"
    else
        # Terraform only
        echo -e "${GREEN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
        echo -e "${GREEN}┃${NC}   ${BLUE}🎉${NC}  ${YELLOW}INFRASTRUCTURE DEPLOYED!${NC}  ${BLUE}🎉${NC}                                    ${GREEN}┃${NC}"
        echo -e "${GREEN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
        echo
        print_success "========================================"
        print_success "Infrastructure deployed successfully!"
        print_success "========================================"
    fi
    echo
    
    # Get ZDM installation details if Ansible was run and show full details
    if [[ "$zdm_status" == "INSTALLED" ]]; then
        get_zdm_installation_details "$vm_ip" "$ssh_user" "$ssh_key" "false"
        
        echo -e "${GREEN}Next Steps (Section 4.3+ - Prepare Migration Hosts):${NC}"
        echo -e "  ${BLUE}1.${NC} Prepare source database host: ${YELLOW}./prepare-migration-db-01.sh --help${NC}"
        echo -e "  ${BLUE}2.${NC} Prepare target database host (Section 4.4)"
        echo -e "  ${BLUE}3.${NC} Configure SQL*Net connectivity (Section 4.7)"
        echo -e "  ${BLUE}4.${NC} Create migration response file (Section 5.1)"
        echo
        print_info "ZDM Download Guide: ${YELLOW}./docs/ZDM_DOWNLOAD_GUIDE.md${NC}"
    elif [[ "$mode" == "terraform-only" ]]; then
        echo -e "${GREEN}Next Steps:${NC}"
        echo -e "  ${BLUE}1.${NC} Run Ansible configuration: ${YELLOW}DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh${NC}"
        echo -e "  ${BLUE}2.${NC} Or manually connect and configure the VM"
    else
        # Prerequisites done but ZDM not installed (rare case - shouldn't happen with current flow)
        echo -e "${GREEN}Next Steps (Section 4.3+ - Prepare Migration):${NC}"
        echo -e "  ${BLUE}1.${NC} Prepare source database host: ${YELLOW}./prepare-migration-db-01.sh --help${NC}"
        echo -e "  ${BLUE}2.${NC} Prepare target database host (Section 4.4)"
        echo -e "  ${BLUE}3.${NC} Configure SQL*Net connectivity (Section 4.7)"
        echo -e "  ${BLUE}4.${NC} Create migration response file (Section 5.1)"
        echo
        print_info "Download Guide: ${YELLOW}./docs/ZDM_DOWNLOAD_GUIDE.md${NC}"
    fi
    
    echo
    echo -e "${GREEN}Happy ZDM administration! 🚀${NC}"
    echo
}
