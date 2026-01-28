#!/bin/bash
################################################################################
# ZDM Download Helper Script
################################################################################
# This script helps you prepare ZDM software for Ansible deployment
# It provides options to download and upload ZDM to the target VM
#
# Usage:
#   ./zdm_download_helper.sh --help
#   ./zdm_download_helper.sh --download
#   ./zdm_download_helper.sh --upload <VM_IP>
################################################################################

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Default values
ZDM_VERSION="21.4"
ZDM_FILENAME="zdm-${ZDM_VERSION}.zip"
ORACLE_DOWNLOAD_PAGE="https://www.oracle.com/database/technologies/rac/zdm-downloads.html"
LOCAL_DOWNLOAD_DIR="$HOME/Downloads"
VM_DEST_DIR="/u02/software"

################################################################################
# Functions
################################################################################

print_header() {
    echo -e "${BLUE}╔══════════════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║${NC}                     ${GREEN}ZDM Download Helper${NC}                                ${BLUE}║${NC}"
    echo -e "${BLUE}╚══════════════════════════════════════════════════════════════════════════╝${NC}"
    echo
}

print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

show_usage() {
    cat << EOF
${GREEN}Usage:${NC}
  $0 [option] [arguments]

${GREEN}Options:${NC}
  ${YELLOW}--download${NC}              Guide through manual download from Oracle
  ${YELLOW}--upload <VM_IP>${NC}        Upload ZDM to VM (requires scp access)
  ${YELLOW}--configure <PATH>${NC}      Configure Ansible to use local file
  ${YELLOW}--check${NC}                 Check if ZDM file exists locally
  ${YELLOW}--help${NC}                  Show this help message

${GREEN}Examples:${NC}
  # Guide through manual download
  $0 --download

  # Upload to VM after manual download
  $0 --upload <YOUR_ZDM_VM_IP>

  # Configure Ansible to use local file
  $0 --configure ~/Downloads/zdm-21.4.zip

  # Check if ZDM exists locally
  $0 --check

${GREEN}Typical Workflow:${NC}
  1. Download ZDM: $0 --download
  2. Upload to VM:  $0 --upload <VM_IP>
     OR
  2. Configure:     $0 --configure ~/Downloads/zdm-21.4.zip
  3. Run Ansible playbook

EOF
}

check_zdm_file() {
    local search_paths=(
        "$LOCAL_DOWNLOAD_DIR/$ZDM_FILENAME"
        "$HOME/Downloads/$ZDM_FILENAME"
        "$PWD/$ZDM_FILENAME"
        "/tmp/$ZDM_FILENAME"
    )

    echo
    print_info "Checking for ZDM file..."
    echo

    for path in "${search_paths[@]}"; do
        if [ -f "$path" ]; then
            local size=$(du -h "$path" | cut -f1)
            print_success "Found: $path (Size: $size)"
            echo "$path"
            return 0
        fi
    done

    print_warning "ZDM file not found in common locations"
    return 1
}

guide_download() {
    print_header
    
    echo -e "${GREEN}Manual Download Guide${NC}"
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════════════════${NC}"
    echo
    echo "ZDM requires Oracle account authentication. Follow these steps:"
    echo
    echo -e "${YELLOW}Step 1: Open Oracle Download Page${NC}"
    echo "   URL: $ORACLE_DOWNLOAD_PAGE"
    echo
    print_info "Opening in browser..."
    
    # Try to open browser
    if command -v open &> /dev/null; then
        open "$ORACLE_DOWNLOAD_PAGE" 2>/dev/null || true
    elif command -v xdg-open &> /dev/null; then
        xdg-open "$ORACLE_DOWNLOAD_PAGE" 2>/dev/null || true
    else
        print_warning "Could not open browser automatically. Please open manually."
    fi
    
    echo
    echo -e "${YELLOW}Step 2: Sign in to Oracle${NC}"
    echo "   - Use your Oracle account credentials"
    echo "   - Create account if you don't have one (free)"
    echo
    echo -e "${YELLOW}Step 3: Accept License Agreement${NC}"
    echo "   - Check 'I agree to the terms'"
    echo
    echo -e "${YELLOW}Step 4: Download ZDM ${ZDM_VERSION}${NC}"
    echo "   - Look for: 'Zero Downtime Migration ${ZDM_VERSION}'"
    echo "   - Click download link"
    echo "   - Save to: $LOCAL_DOWNLOAD_DIR/"
    echo
    echo -e "${YELLOW}Step 5: Verify Download${NC}"
    echo "   After download completes, run: $0 --check"
    echo
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════════════════${NC}"
    echo
    print_info "Press Enter when download is complete..."
    read
    
    # Check if file exists now
    if check_zdm_file > /dev/null 2>&1; then
        local zdm_path=$(check_zdm_file)
        echo
        print_success "Download verified!"
        print_info "Next step: Upload to VM with: $0 --upload <VM_IP>"
        print_info "Or configure Ansible with: $0 --configure $zdm_path"
    else
        echo
        print_error "Download not found. Please download and save to: $LOCAL_DOWNLOAD_DIR/"
    fi
}

upload_to_vm() {
    local vm_ip="$1"
    
    if [ -z "$vm_ip" ]; then
        print_error "VM IP address required"
        echo "Usage: $0 --upload <VM_IP>"
        exit 1
    fi
    
    print_header
    
    # Find ZDM file
    local zdm_file=$(check_zdm_file || echo "")
    
    if [ -z "$zdm_file" ]; then
        print_error "ZDM file not found!"
        echo
        echo "Please download ZDM first: $0 --download"
        exit 1
    fi
    
    echo
    echo -e "${GREEN}Uploading ZDM to VM${NC}"
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════════════════${NC}"
    echo
    print_info "Source: $zdm_file"
    print_info "Target: zdmadmin@${vm_ip}:${VM_DEST_DIR}/"
    echo
    
    # Prompt for SSH user
    read -p "SSH user [zdmadmin]: " ssh_user
    ssh_user=${ssh_user:-zdmadmin}
    
    # Prompt for SSH key path
    read -p "SSH key path (leave empty for default): " ssh_key
    
    # Build SCP command
    local scp_cmd="scp"
    if [ -n "$ssh_key" ]; then
        scp_cmd="$scp_cmd -i $ssh_key"
    fi
    scp_cmd="$scp_cmd $zdm_file ${ssh_user}@${vm_ip}:${VM_DEST_DIR}/"
    
    echo
    print_info "Running: $scp_cmd"
    echo
    
    # Execute upload
    if $scp_cmd; then
        echo
        print_success "Upload completed successfully!"
        echo
        print_info "Next steps:"
        echo "  1. Run Ansible playbook: ansible-playbook -i inventory/hosts.ini playbook.yml --tags section-4.1"
        echo "  2. Or use deployment script: ./deploy-zdm.sh"
    else
        echo
        print_error "Upload failed!"
        print_info "Check SSH access and try again"
        exit 1
    fi
}

configure_ansible() {
    local file_path="$1"
    
    if [ -z "$file_path" ]; then
        print_error "File path required"
        echo "Usage: $0 --configure <PATH_TO_ZDM_ZIP>"
        exit 1
    fi
    
    if [ ! -f "$file_path" ]; then
        print_error "File not found: $file_path"
        exit 1
    fi
    
    print_header
    
    echo -e "${GREEN}Configuring Ansible${NC}"
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════════════════${NC}"
    echo
    
    # Get absolute path
    local abs_path=$(cd "$(dirname "$file_path")" && pwd)/$(basename "$file_path")
    
    print_info "ZDM file: $abs_path"
    echo
    
    # Check if group_vars file exists
    local group_vars_file="ansible/group_vars/zdm_hosts.yml"
    
    if [ ! -f "$group_vars_file" ]; then
        print_error "Group vars file not found: $group_vars_file"
        print_info "Make sure you're running from project root"
        exit 1
    fi
    
    # Check if variable already exists
    if grep -q "^zdm_local_file_path:" "$group_vars_file"; then
        print_warning "Variable already exists in $group_vars_file"
        read -p "Overwrite? (y/N): " confirm
        if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
            print_info "Cancelled"
            exit 0
        fi
        # Remove old variable
        sed -i.bak '/^zdm_local_file_path:/d' "$group_vars_file"
    fi
    
    # Add variable
    echo "zdm_local_file_path: \"$abs_path\"" >> "$group_vars_file"
    
    print_success "Configuration updated!"
    echo
    print_info "Variable added to: $group_vars_file"
    print_info "Value: zdm_local_file_path: \"$abs_path\""
    echo
    print_info "Next step: Run Ansible playbook"
    echo "  ansible-playbook -i inventory/hosts.ini playbook.yml --tags section-4.1"
}

################################################################################
# Main
################################################################################

main() {
    case "${1:-}" in
        --download)
            guide_download
            ;;
        --upload)
            upload_to_vm "$2"
            ;;
        --configure)
            configure_ansible "$2"
            ;;
        --check)
            print_header
            zdm_file=$(check_zdm_file || echo "")
            echo
            if [ -n "$zdm_file" ]; then
                print_success "Ready for upload or configuration"
            else
                print_warning "Download ZDM first: $0 --download"
            fi
            ;;
        --help|-h|"")
            print_header
            show_usage
            ;;
        *)
            print_error "Unknown option: $1"
            echo
            show_usage
            exit 1
            ;;
    esac
}

main "$@"
