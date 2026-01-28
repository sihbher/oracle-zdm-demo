#!/bin/bash
################################################################################
# ZDM Service Host Deployment - Master Script
################################################################################
# This script orchestrates the deployment of Oracle ZDM Service Host
# It uses modular library scripts for Terraform and Ansible operations
#
# BASIC USAGE:
#   ./deploy-zdm.sh                    - Full deployment (Terraform + Ansible)
#   ./deploy-zdm.sh --destroy          - Destroy all infrastructure
#   ./deploy-zdm.sh --validate         - Validate prerequisites only
#   ./deploy-zdm.sh --help             - Show detailed help
#
# ANSIBLE CONTROL PARAMETERS:
#   --from-step STEP    Start from specific step (step1-step5 or tag name)
#                       Useful for resuming after failures or skipping completed steps
#
#   --tags TAGS         Run only specific tags (comma-separated)
#                       More precise control than --from-step
#
#   --skip-tags TAGS    Skip specific tags (comma-separated)
#                       Useful for omitting already-completed sections
#
# AVAILABLE STEPS/TAGS:
#   step1 / user        - ZDM user and directory setup (Section 3.1)
#   step2 / os          - OS requirements, packages, kernel (Section 3.2)
#   step3 / network     - Network config, /etc/hosts, DNS (Section 3.2)
#   step4 / system      - Disk setup, firewall configuration
#   step5 / zdm         - ZDM software download, extract, install (Section 4.1)
#   prerequisites       - All of step1+step2+step3
#
# DEPLOYMENT MODES (via environment variable):
#   DEPLOYMENT_MODE=fresh           - Clean state, full Terraform + Ansible (default)
#   DEPLOYMENT_MODE=ansible-only    - Skip Terraform, reuse existing VM, run Ansible
#   DEPLOYMENT_MODE=terraform-only  - Deploy infrastructure only, skip Ansible
#
# COMMON USE CASES:
#
# 1. FULL DEPLOYMENT (first time):
#    ./deploy-zdm.sh
#
# 2. RETRY FAILED ZDM INSTALLATION (most common after error):
#    DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh --from-step step5
#
# 3. RE-DOWNLOAD ZDM (if download failed or file corrupted):
#    - First, remove existing file:
#      ssh -i temp_ssh_key azureadmin@<VM-IP> "sudo rm -f /u01/app/software/*.zip"
#    - Then re-run from step5:
#      DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh --from-step step5
#
# 4. RETRY SYSTEM SETUP + ZDM INSTALL:
#    DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh --tags "step4,step5"
#
# 5. SKIP USER SETUP (if already exists):
#    ./deploy-zdm.sh --skip-tags step1
#
# 6. RUN ONLY SPECIFIC CONFIGURATION:
#    DEPLOYMENT_MODE=ansible-only ./deploy-zdm.sh --tags "network,system"
#
# 7. FRESH DEPLOYMENT STARTING FROM NETWORK CONFIG:
#    ./deploy-zdm.sh --from-step step3
#
# NOTES:
#   - Parameters --from-step and --tags are mutually exclusive (use one or the other)
#   - In ansible-only mode, VM must already exist and be accessible
#   - All Ansible tasks are idempotent (safe to re-run)
#   - Use --validate first to check prerequisites before deployment
#
################################################################################

set -e  # Exit on error

# Script directory (project root)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="${SCRIPT_DIR}/deploy"
TERRAFORM_DIR="${SCRIPT_DIR}/terraform"
ANSIBLE_DIR="${SCRIPT_DIR}/ansible"
VENV_DIR="${SCRIPT_DIR}/.venv-ansible215"

# Ansible execution parameters
ANSIBLE_START_STEP=""
ANSIBLE_TAGS=""
ANSIBLE_SKIP_TAGS=""

################################################################################
# Load Library Functions
################################################################################

# Load common functions (print helpers, env loading, prerequisites)
source "${DEPLOY_DIR}/lib/common.sh"

# Load Azure validation functions
source "${DEPLOY_DIR}/lib/azure.sh"

# Load Terraform functions
source "${DEPLOY_DIR}/lib/terraform.sh"

# Load Ansible functions
source "${DEPLOY_DIR}/lib/ansible.sh"

################################################################################
# Main Deployment Logic
################################################################################

run_deployment() {
    # Run Terraform only if not ansible-only mode
    if [[ "${DEPLOYMENT_MODE}" != "ansible-only" ]]; then
        run_terraform_deployment
    fi
    
    # Run Ansible unless terraform-only mode
    if [[ "${DEPLOYMENT_MODE}" != "terraform-only" ]]; then
        # Validate and request JIT access if policy exists
        if validate_jit_policies; then
            request_jit_access
        fi
        
        generate_ansible_inventory
        run_ansible_playbook "${ANSIBLE_TAGS}" "${ANSIBLE_START_STEP}" "${ANSIBLE_SKIP_TAGS}"
    fi
    
    # Show detailed deployment summary (includes success message at the end)
    show_deployment_summary "${DEPLOYMENT_MODE}"
}

################################################################################
# Parse Command Line Arguments
################################################################################

parse_arguments() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --from-step)
                ANSIBLE_START_STEP="$2"
                shift 2
                ;;
            --tags)
                ANSIBLE_TAGS="$2"
                shift 2
                ;;
            --skip-tags)
                ANSIBLE_SKIP_TAGS="$2"
                shift 2
                ;;
            --destroy|--validate|--help|-h)
                # These are handled in main()
                return
                ;;
            deploy|"")
                # Default deploy action
                return
                ;;
            *)
                # Unknown option, will be handled in main()
                return
                ;;
        esac
    done
}

################################################################################
# Usage Information
################################################################################

show_usage() {
    cat << EOF
${BLUE}ZDM Service Host Deployment Script${NC}

${GREEN}Usage:${NC}
  $0 [option]

${GREEN}Options:${NC}
  ${YELLOW}(no option)${NC}        - Deploy ZDM infrastructure
  ${YELLOW}--destroy${NC}          - Destroy all deployed resources
  ${YELLOW}--validate${NC}         - Validate configuration only (no deployment)
  ${YELLOW}--from-step STEP${NC}   - Start Ansible from specific step (step1-5 or tag name)
  ${YELLOW}--tags TAGS${NC}        - Run specific Ansible tags (comma-separated)
  ${YELLOW}--skip-tags TAGS${NC}   - Skip specific Ansible tags (comma-separated)
  ${YELLOW}--help${NC}             - Show this help message

${GREEN}Deployment Modes (set in .env):${NC}
  ${YELLOW}DEPLOYMENT_MODE=fresh${NC}           - Clean state, deploy infrastructure + run Ansible (default)
  ${YELLOW}DEPLOYMENT_MODE=ansible-only${NC}    - Reuse existing VM, run Ansible configuration only
  ${YELLOW}DEPLOYMENT_MODE=terraform-only${NC}  - Deploy infrastructure only, skip Ansible setup

${GREEN}Ansible Step Control Examples:${NC}
  
  ${CYAN}# Scenario 1: ZDM installation failed, retry just that step${NC}
  DEPLOYMENT_MODE=ansible-only $0 --from-step step5
  
  ${CYAN}# Scenario 2: ZDM download failed, remove file and retry${NC}
  ssh -i temp_ssh_key azureadmin@VM-IP "sudo rm -f /u01/app/software/*.zip"
  DEPLOYMENT_MODE=ansible-only $0 --from-step step5
  
  ${CYAN}# Scenario 3: Start from system setup (skip user/os/network)${NC}
  $0 --from-step step4
  
  ${CYAN}# Scenario 4: Run only specific roles${NC}
  $0 --tags "system,zdm"
  $0 --tags step5
  
  ${CYAN}# Scenario 5: Re-apply network and system configuration${NC}
  DEPLOYMENT_MODE=ansible-only $0 --tags "step3,step4"
  
  ${CYAN}# Scenario 6: Skip prerequisites (user already configured)${NC}
  $0 --skip-tags "prerequisites"
  
  ${CYAN}# Scenario 7: Full deployment but skip user setup${NC}
  $0 --skip-tags step1

${GREEN}Available Ansible Steps/Tags:${NC}
  ${YELLOW}step1${NC} / ${YELLOW}user${NC}            - User and directory setup (Section 3.1)
  ${YELLOW}step2${NC} / ${YELLOW}os${NC}              - OS requirements and packages (Section 3.2)
  ${YELLOW}step3${NC} / ${YELLOW}network${NC}         - Network configuration (Section 3.2)
  ${YELLOW}step4${NC} / ${YELLOW}system${NC}          - System setup (disk, firewall)
  ${YELLOW}step5${NC} / ${YELLOW}zdm${NC}             - ZDM software installation (Section 4.1)
  ${YELLOW}prerequisites${NC}      - All steps 1-3 (user + OS + network)

${GREEN}What Each Step Does (step5 - ZDM Installation):${NC}
  ${YELLOW}1.${NC} Check if ZDM binary already exists in /u01/app/software/
  ${YELLOW}2.${NC} Download ZDM from Azure Storage Account (using Managed Identity)
  ${YELLOW}3.${NC} Extract ZDM installation files to temp directory
  ${YELLOW}4.${NC} Run zdminstall.sh setup -zdmhome -zdmbase
  ${YELLOW}5.${NC} Configure ZDM environment variables
  ${YELLOW}6.${NC} Start ZDM service
  ${YELLOW}7.${NC} Validate installation with zdmcli

${GREEN}Standard Deployment Examples:${NC}
  $0                      # Full deployment (fresh mode)
  $0 --validate           # Check prerequisites and validate
  $0 --destroy            # Remove all resources

${GREEN}Troubleshooting Common Errors:${NC}
  ${YELLOW}Error:${NC} "ZDM installation failed"
  ${CYAN}Solution:${NC} DEPLOYMENT_MODE=ansible-only $0 --from-step step5
  
  ${YELLOW}Error:${NC} "Invalid option '/u01/app/software/file.zip'"
  ${CYAN}Solution:${NC} This is fixed in current version, just retry step5
  
  ${YELLOW}Error:${NC} "Download failed from Azure Storage"
  ${CYAN}Solution:${NC} Check Managed Identity permissions, then:
            ssh -i temp_ssh_key azureadmin@VM-IP "sudo rm -f /u01/app/software/*.zip"
            DEPLOYMENT_MODE=ansible-only $0 --from-step step5
  
  ${YELLOW}Error:${NC} "Task took too long before error"
  ${CYAN}Solution:${NC} Skip completed steps with --from-step or --skip-tags

${GREEN}Prerequisites:${NC}
  1. Create .env file: cp .env.example .env
  2. Edit .env with your values
  3. Ensure Resource Group and VNet exist
  4. Run: $0 --validate

${GREEN}Modular Library Structure:${NC}
  deploy/lib/
  ├── common.sh           - Common utilities and environment setup
  ├── azure.sh            - Azure validation and JIT access
  ├── terraform.sh        - Terraform deployment functions
  └── ansible.sh          - Ansible configuration functions

EOF
}

################################################################################
# Main Entry Point
################################################################################

main() {
    # Parse arguments first
    parse_arguments "$@"
    
    # Get the main action (first argument)
    local option="${1:-deploy}"
    
    # Show header
    print_header "Oracle ZDM Service Host - Terraform Deployment"
    
    case "$option" in
        --destroy)
            load_env_file
            check_prerequisites
            prepare_ssh_keys
            run_terraform_destroy
            ;;
        --validate)
            load_env_file
            check_prerequisites
            validate_existing_resources
            prepare_ssh_keys
            run_terraform_validation
            ;;
        --help|-h)
            show_usage
            ;;
        --from-step|--tags|--skip-tags)
            # These are parameters for Ansible, treat as deploy
            load_env_file
            check_prerequisites
            
            fetch_managed_identity_id
            
            if [[ "${DEPLOYMENT_MODE}" != "terraform-only" ]]; then
                setup_ansible_venv
            fi
            
            if [[ "${DEPLOYMENT_MODE}" != "ansible-only" ]]; then
                validate_existing_resources
            fi
            
            prepare_ssh_keys
            handle_deployment_mode
            run_deployment
            ;;
        deploy|"")
            load_env_file
            check_prerequisites
            
            fetch_managed_identity_id
            
            if [[ "${DEPLOYMENT_MODE}" != "terraform-only" ]]; then
                setup_ansible_venv
            fi
            
            if [[ "${DEPLOYMENT_MODE}" != "ansible-only" ]]; then
                validate_existing_resources
            fi
            
            prepare_ssh_keys
            handle_deployment_mode
            run_deployment
            ;;
        *)
            print_error "Unknown option: $option"
            echo
            show_usage
            exit 1
            ;;
    esac
}

# Run main function
main "$@"
