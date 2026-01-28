#!/bin/bash
################################################################################
# Common Functions Library
################################################################################
# Shared utility functions for ZDM deployment scripts
################################################################################

# Colors for output
export RED='\033[0;31m'
export GREEN='\033[0;32m'
export YELLOW='\033[1;33m'
export BLUE='\033[0;34m'
export NC='\033[0m' # No Color

################################################################################
# Print Functions
################################################################################

print_header() {
    echo -e "\n${BLUE}============================================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}============================================================${NC}\n"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

################################################################################
# Environment Variables Loading
################################################################################

load_env_file() {
    local env_file="${SCRIPT_DIR}/.env"
    
    if [ ! -f "$env_file" ]; then
        print_error "Environment file not found: $env_file"
        print_info "Please create it from the example:"
        echo "  cp ${SCRIPT_DIR}/.env.example ${SCRIPT_DIR}/.env"
        echo "  nano ${SCRIPT_DIR}/.env"
        exit 1
    fi
    
    print_info "Loading environment variables from .env..."
    
    # Load raw variables from .env file
    set -a
    source "$env_file"
    set +a
    
    # Set default deployment mode if not specified
    DEPLOYMENT_MODE="${DEPLOYMENT_MODE:-fresh}"
    
    # Auto-detect Azure subscription if not provided
    if [ -z "$AZURE_SUBSCRIPTION_ID" ]; then
        AZURE_SUBSCRIPTION_ID=$(az account show --query id -o tsv 2>/dev/null)
        if [ -n "$AZURE_SUBSCRIPTION_ID" ]; then
            print_info "Auto-detected subscription: $AZURE_SUBSCRIPTION_ID"
        fi
    fi
    
    # Convert to Terraform variable format (only export if value exists)
    [ -n "$AZURE_SUBSCRIPTION_ID" ] && export ARM_SUBSCRIPTION_ID="${AZURE_SUBSCRIPTION_ID}"
    [ -n "$AZ_LOCATION" ] && export TF_VAR_location="${AZ_LOCATION}"
    [ -n "$AZ_RESOURCE_GROUP" ] && export TF_VAR_resource_group_name="${AZ_RESOURCE_GROUP}"
    [ -n "$AZ_VNET_NAME" ] && export TF_VAR_vnet_name="${AZ_VNET_NAME}"
    [ -n "$SUBNET_NAME" ] && export TF_VAR_subnet_name="${SUBNET_NAME}"
    [ -n "$SUBNET_ADDRESS_PREFIX" ] && export TF_VAR_subnet_address_prefix="${SUBNET_ADDRESS_PREFIX}"
    [ -n "$ALLOWED_SSH_SOURCES" ] && export TF_VAR_allowed_ssh_sources="${ALLOWED_SSH_SOURCES}"
    [ -n "$VM_NAME" ] && export TF_VAR_vm_name="${VM_NAME}"
    [ -n "$VM_SIZE" ] && export TF_VAR_vm_size="${VM_SIZE}"
    [ -n "$SSH_USER" ] && export TF_VAR_admin_username="${SSH_USER}"
    [ -n "$SSH_PRIVATE_KEY_FILE" ] && export TF_VAR_ssh_private_key_file="${SSH_PRIVATE_KEY_FILE}"
    [ -n "$SSH_PUBLIC_KEY" ] && export TF_VAR_ssh_public_key="${SSH_PUBLIC_KEY}"
    [ -n "$ORACLE_LINUX_PUBLISHER" ] && export TF_VAR_oracle_linux_publisher="${ORACLE_LINUX_PUBLISHER}"
    [ -n "$ORACLE_LINUX_OFFER" ] && export TF_VAR_oracle_linux_offer="${ORACLE_LINUX_OFFER}"
    [ -n "$ORACLE_LINUX_SKU" ] && export TF_VAR_oracle_linux_sku="${ORACLE_LINUX_SKU}"
    [ -n "$ORACLE_LINUX_VERSION" ] && export TF_VAR_oracle_linux_version="${ORACLE_LINUX_VERSION}"
    [ -n "$OS_DISK_TYPE" ] && export TF_VAR_os_disk_type="${OS_DISK_TYPE}"
    [ -n "$OS_DISK_SIZE_GB" ] && export TF_VAR_os_disk_size_gb="${OS_DISK_SIZE_GB}"
    [ -n "$DATA_DISK_TYPE" ] && export TF_VAR_data_disk_type="${DATA_DISK_TYPE}"
    [ -n "$DATA_DISK_SIZE_GB" ] && export TF_VAR_data_disk_size_gb="${DATA_DISK_SIZE_GB}"
    [ -n "$ENABLE_AUTO_SETUP" ] && export TF_VAR_enable_auto_setup="${ENABLE_AUTO_SETUP}"
    
    # Auto-shutdown configuration
    [ -n "$ENABLE_AUTO_SHUTDOWN" ] && export TF_VAR_enable_auto_shutdown="${ENABLE_AUTO_SHUTDOWN}"
    [ -n "$AUTO_SHUTDOWN_TIME" ] && export TF_VAR_auto_shutdown_time="${AUTO_SHUTDOWN_TIME}"
    [ -n "$AUTO_SHUTDOWN_TIMEZONE" ] && export TF_VAR_auto_shutdown_timezone="${AUTO_SHUTDOWN_TIMEZONE}"
    [ -n "$AUTO_SHUTDOWN_NOTIFICATION_ENABLED" ] && export TF_VAR_auto_shutdown_notification_enabled="${AUTO_SHUTDOWN_NOTIFICATION_ENABLED}"
    [ -n "$AUTO_SHUTDOWN_NOTIFICATION_EMAIL" ] && export TF_VAR_auto_shutdown_notification_email="${AUTO_SHUTDOWN_NOTIFICATION_EMAIL}"
    [ -n "$AUTO_SHUTDOWN_NOTIFICATION_MINUTES" ] && export TF_VAR_auto_shutdown_notification_minutes="${AUTO_SHUTDOWN_NOTIFICATION_MINUTES}"
    
    # Managed Identity for binary downloads
    [ -n "$USER_ASSIGNED_IDENTITY_NAME" ] && export TF_VAR_user_assigned_identity_name="${USER_ASSIGNED_IDENTITY_NAME}"
    [ -n "$USER_ASSIGNED_IDENTITY_RG" ] && export TF_VAR_user_assigned_identity_rg="${USER_ASSIGNED_IDENTITY_RG}"
    
    # JIT Access configuration
    JIT_ENABLED="${JIT_ENABLED:-true}"
    JIT_MAX_DURATION_HOURS="${JIT_MAX_DURATION_HOURS:-3}"
    JIT_DURATION_HOURS="${JIT_DURATION_HOURS:-3}"
    
    export TF_VAR_jit_enabled="${JIT_ENABLED}"
    export TF_VAR_jit_max_duration_hours="${JIT_MAX_DURATION_HOURS}"
    
    # Build tags JSON from individual tag variables (only include non-empty tags)
    local tags_json='{'
    local first_tag=true
    
    if [ -n "$TAG_ENVIRONMENT" ]; then
        tags_json+="\"Environment\":\"$TAG_ENVIRONMENT\""
        first_tag=false
    fi
    
    if [ -n "$TAG_PURPOSE" ]; then
        [ "$first_tag" = false ] && tags_json+=","
        tags_json+="\"Purpose\":\"$TAG_PURPOSE\""
        first_tag=false
    fi
    
    if [ -n "$TAG_PROJECT" ]; then
        [ "$first_tag" = false ] && tags_json+=","
        tags_json+="\"Project\":\"$TAG_PROJECT\""
        first_tag=false
    fi
    
    if [ -n "$TAG_OWNER" ]; then
        [ "$first_tag" = false ] && tags_json+=","
        tags_json+="\"Owner\":\"$TAG_OWNER\""
        first_tag=false
    fi
    
    # Always add ManagedBy tag
    [ "$first_tag" = false ] && tags_json+=","
    tags_json+="\"ManagedBy\":\"Terraform\""
    tags_json+='}'
    
    export TF_VAR_tags="$tags_json"
    
    print_success "Environment variables loaded and converted to Terraform format"
}

################################################################################
# Azure Managed Identity Helper
################################################################################

fetch_managed_identity_id() {
    print_header "Retrieving Managed Identity Resource ID"
    
    # Check if required variables are set
    if [ -z "$USER_ASSIGNED_IDENTITY" ] || [ -z "$SOFTWARE_RG" ]; then
        print_error "USER_ASSIGNED_IDENTITY and SOFTWARE_RG must be set in .env"
        exit 1
    fi
    
    print_info "Fetching Managed Identity: ${USER_ASSIGNED_IDENTITY}"
    print_info "From Resource Group: ${SOFTWARE_RG}"
    
    # Get the full resource ID
    USER_ASSIGNED_IDENTITY_ID=$(az identity show \
        --name "${USER_ASSIGNED_IDENTITY}" \
        --resource-group "${SOFTWARE_RG}" \
        --query id \
        --output tsv 2>&1)
    
    if [ $? -ne 0 ]; then
        print_error "Failed to retrieve Managed Identity"
        print_error "Error: ${USER_ASSIGNED_IDENTITY_ID}"
        print_info "Verify that the identity '${USER_ASSIGNED_IDENTITY}' exists in resource group '${SOFTWARE_RG}'"
        exit 1
    fi
    
    # Fix Azure casing bug (resourcegroups -> resourceGroups)
    USER_ASSIGNED_IDENTITY_ID=$(echo "${USER_ASSIGNED_IDENTITY_ID}" | sed 's/resourcegroups/resourceGroups/g')
    
    # Export for use in other functions
    export USER_ASSIGNED_IDENTITY_ID
    
    print_success "Managed Identity ID retrieved successfully"
    print_info "ID: ${USER_ASSIGNED_IDENTITY_ID}"
}

################################################################################
# Prerequisites Check
################################################################################

check_prerequisites() {
    print_header "Checking Prerequisites"
    
    local errors=0
    
    # Check if Azure CLI is installed
    if ! command -v az &> /dev/null; then
        print_error "Azure CLI is not installed"
        print_info "Install from: https://docs.microsoft.com/en-us/cli/azure/install-azure-cli"
        ((errors++))
    else
        print_success "Azure CLI is installed"
    fi
    
    # Check if Terraform is installed
    if ! command -v terraform &> /dev/null; then
        print_error "Terraform is not installed"
        print_info "Install from: https://www.terraform.io/downloads"
        ((errors++))
    else
        local tf_version=$(terraform version -json | jq -r '.terraform_version')
        print_success "Terraform is installed (v${tf_version})"
    fi
    
    # Check if jq is installed
    if ! command -v jq &> /dev/null; then
        print_warning "jq is not installed (optional but recommended)"
        print_info "Install with: brew install jq"
    else
        print_success "jq is installed"
    fi
    
    # Check if ssh-keygen is installed
    if ! command -v ssh-keygen &> /dev/null; then
        print_error "ssh-keygen is not installed"
        ((errors++))
    else
        print_success "ssh-keygen is installed"
    fi
    
    # Check Python 3 (for Ansible venv)
    if ! command -v python3 &> /dev/null; then
        print_error "Python 3 is not installed"
        print_info "Install with: brew install python3"
        ((errors++))
    else
        local py_version=$(python3 --version 2>&1 | awk '{print $2}')
        print_success "Python 3 is installed (v${py_version})"
    fi
    
    # Check Azure login status
    if ! az account show &> /dev/null; then
        print_error "Not logged in to Azure CLI"
        print_info "Please run: az login"
        ((errors++))
    else
        local account_name=$(az account show --query name -o tsv)
        print_success "Logged in to Azure: $account_name"
    fi
    
    # Check subscription
    if [ -n "$ARM_SUBSCRIPTION_ID" ]; then
        if az account show --subscription "$ARM_SUBSCRIPTION_ID" &> /dev/null; then
            az account set --subscription "$ARM_SUBSCRIPTION_ID"
            print_success "Using subscription: $ARM_SUBSCRIPTION_ID"
        else
            print_error "Subscription not found: $ARM_SUBSCRIPTION_ID"
            ((errors++))
        fi
    fi
    
    if [ $errors -gt 0 ]; then
        print_error "Prerequisites check failed with $errors error(s)"
        exit 1
    fi
    
    print_success "All prerequisites satisfied"
}

################################################################################
# SSH Key Validation
################################################################################

prepare_ssh_keys() {
    print_header "Preparing SSH Keys"
    
    local errors=0
    local ssh_key_path="$TF_VAR_ssh_private_key_file"
    
    # Expand tilde for validation only
    local expanded_path="${ssh_key_path/#\~/$HOME}"
    
    # Validate SSH private key exists
    if [ -z "$ssh_key_path" ] || [ ! -f "$expanded_path" ]; then
        print_error "SSH private key not found: ${ssh_key_path:-not set}"
        print_info "Generate with: ssh-keygen -t rsa -b 4096 -f ~/.ssh/azure_rsa_key"
        print_info "Then update .env: SSH_PRIVATE_KEY_FILE=~/.ssh/azure_rsa_key"
        ((errors++))
    else
        print_success "SSH private key found: $ssh_key_path"
        
        # Validate SSH key type (Azure only supports RSA keys)
        print_info "Validating SSH key type..."
        local ssh_key_type=$(ssh-keygen -l -f "$expanded_path" 2>/dev/null | awk '{print $NF}' | tr -d '()')
        
        if [ "$ssh_key_type" != "RSA" ]; then
            print_error "Azure VMs only support RSA SSH keys"
            print_error "Your key type: ${ssh_key_type}"
            echo ""
            print_warning "Please generate a new RSA key with:"
            echo "  ssh-keygen -t rsa -b 4096 -f ~/.ssh/azure_rsa_key"
            echo ""
            print_warning "Then update your .env file:"
            echo "  SSH_PRIVATE_KEY_FILE=~/.ssh/azure_rsa_key"
            ((errors++))
        else
            print_success "SSH key validated: RSA key"
        fi
    fi
    
    if [ $errors -gt 0 ]; then
        print_error "SSH key validation failed with $errors error(s)"
        exit 1
    fi
    
    print_success "SSH keys ready for deployment"
    
    # Display SSH connection information if in ansible-only mode
    if [[ "${DEPLOYMENT_MODE}" == "ansible-only" ]]; then
        echo ""
        print_info "SSH Connection Information:"
        echo ""
        local vm_ip=$(az vm list-ip-addresses -g "${TF_VAR_resource_group_name}" -n "${TF_VAR_vm_name}" --query "[0].virtualMachine.network.publicIpAddresses[0].ipAddress" -o tsv 2>/dev/null)
        if [ -n "$vm_ip" ]; then
            echo "  ${GREEN}SSH Command:${NC}"
            echo "    ssh -i ${TF_VAR_ssh_private_key_file} ${TF_VAR_admin_username}@${vm_ip}"
        fi
        echo ""
    fi
}

################################################################################
# Deployment Mode Handler
################################################################################

handle_deployment_mode() {
    print_header "Preparing Deployment"
    
    case "${DEPLOYMENT_MODE}" in
        fresh)
            print_info "Deployment Mode: FRESH - Clean state, deploy infrastructure + run Ansible"
            cd "$TERRAFORM_DIR"
            rm -rf .terraform/ .terraform.lock.hcl
            rm -f terraform.tfstate terraform.tfstate.backup
            rm -f tfplan *.tfplan
            print_success "Terraform state cleaned for fresh deployment"
            ;;
        ansible-only)
            print_info "Deployment Mode: ANSIBLE-ONLY - Skip Terraform, run Ansible only"
            print_warning "Assuming VM is already deployed"
            ;;
        terraform-only)
            print_info "Deployment Mode: TERRAFORM-ONLY - Deploy infrastructure, skip Ansible"
            ;;
        *)
            print_error "Invalid DEPLOYMENT_MODE: ${DEPLOYMENT_MODE}"
            print_info "Valid modes: fresh, ansible-only, terraform-only"
            exit 1
            ;;
    esac
}
