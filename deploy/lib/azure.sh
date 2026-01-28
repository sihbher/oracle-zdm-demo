#!/bin/bash
################################################################################
# Azure Validation Functions Library
################################################################################
# Functions for validating Azure resources and JIT access
################################################################################

################################################################################
# Azure Resource Validation
################################################################################

validate_existing_resources() {
    print_header "Validating Existing Azure Resources"
    
    local errors=0
    
    # Check Resource Group
    print_info "Checking Resource Group: ${TF_VAR_resource_group_name}"
    if az group show --name "$TF_VAR_resource_group_name" &> /dev/null; then
        print_success "Resource Group exists: ${TF_VAR_resource_group_name}"
    else
        print_error "Resource Group not found: ${TF_VAR_resource_group_name}"
        print_info "Create with: az group create --name ${TF_VAR_resource_group_name} --location ${TF_VAR_location}"
        ((errors++))
    fi
    
    # Check Virtual Network
    print_info "Checking Virtual Network: ${TF_VAR_vnet_name}"
    if az network vnet show --resource-group "$TF_VAR_resource_group_name" --name "$TF_VAR_vnet_name" &> /dev/null; then
        print_success "Virtual Network exists: ${TF_VAR_vnet_name}"
        
        # Show VNet address space
        local address_space=$(az network vnet show \
            --resource-group "$TF_VAR_resource_group_name" \
            --name "$TF_VAR_vnet_name" \
            --query "addressSpace.addressPrefixes[0]" -o tsv)
        print_info "VNet address space: $address_space"
    else
        print_error "Virtual Network not found: ${TF_VAR_vnet_name}"
        print_info "Create with: az network vnet create --resource-group ${TF_VAR_resource_group_name} --name ${TF_VAR_vnet_name} --address-prefix 10.2.0.0/16"
        ((errors++))
    fi
    
    if [ $errors -gt 0 ]; then
        print_error "Resource validation failed with $errors error(s)"
        print_warning "Please create the missing resources before continuing"
        exit 1
    fi
    
    print_success "All required resources exist"
}

################################################################################
# JIT Access Management
################################################################################

validate_jit_policies() {
    print_header "Validating JIT Access Policies"
    
    # Check if JIT is enabled in configuration
    if [[ "${JIT_ENABLED}" != "true" ]]; then
        print_info "JIT access is disabled in configuration"
        return 1
    fi
    
    # Get VM name from environment
    local vm_name="${TF_VAR_vm_name}"
    local rg_name="${TF_VAR_resource_group_name}"
    local location="${TF_VAR_location}"
    
    print_info "Checking for JIT policy: JIT-SSH-Policy-${vm_name}"
    
    # Check if JIT policy exists
    local jit_policies=$(az rest \
        --method GET \
        --uri "https://management.azure.com/subscriptions/${ARM_SUBSCRIPTION_ID}/resourceGroups/${rg_name}/providers/Microsoft.Security/locations/${location}/jitNetworkAccessPolicies?api-version=2020-01-01" \
        --query "value[].name" \
        -o tsv 2>/dev/null || echo "")
    
    if echo "${jit_policies}" | grep -q "JIT-SSH-Policy-${vm_name}"; then
        print_success "JIT policy found: JIT-SSH-Policy-${vm_name}"
        return 0
    else
        print_warning "JIT policy not found for ${vm_name}"
        print_info "JIT may be disabled or policy creation failed during Terraform deployment"
        print_info "Continuing without JIT validation (NSG rules will still apply)"
        return 1
    fi
}

request_jit_access() {
    print_header "Requesting Just-In-Time VM Access"
    
    # Get current public IP
    local current_ip=$(curl -s https://api.ipify.org)
    print_info "Current public IP: ${current_ip}"
    
    # Calculate JIT end time (compatible with macOS and Linux)
    local end_time_utc
    if date -v+1d &> /dev/null; then
        # macOS (BSD date)
        end_time_utc=$(date -u -v+${JIT_DURATION_HOURS}H '+%Y-%m-%dT%H:%M:%S')
    else
        # Linux (GNU date)
        end_time_utc=$(date -u -d "+${JIT_DURATION_HOURS} hours" '+%Y-%m-%dT%H:%M:%S')
    fi
    print_info "JIT access until: ${end_time_utc}"
    
    local vm_name="${TF_VAR_vm_name}"
    local rg_name="${TF_VAR_resource_group_name}"
    local location="${TF_VAR_location}"
    
    # Check if there's already an active JIT request
    print_info "Checking for existing JIT access..."
    local existing_jit=$(az rest \
        --method GET \
        --uri "https://management.azure.com/subscriptions/${ARM_SUBSCRIPTION_ID}/resourceGroups/${rg_name}/providers/Microsoft.Security/locations/${location}/jitNetworkAccessPolicies/JIT-SSH-Policy-${vm_name}?api-version=2020-01-01" \
        --query "properties.requests[-1:][].{endTimeUtc:virtualMachines[0].ports[0].endTimeUtc, status:virtualMachines[0].ports[0].status}" \
        -o json 2>/dev/null || echo "[]")
    
    # Check if there's an active request (not expired and status is Initiated)
    if echo "${existing_jit}" | grep -q "Initiated"; then
        print_warning "JIT access already active for ${vm_name}, skipping request"
        return 0
    fi
    
    print_info "Requesting new JIT access for ${vm_name}..."
    
    # Create JIT request JSON
    local jit_request=$(cat <<EOF
{
  "virtualMachines": [
    {
      "id": "/subscriptions/${ARM_SUBSCRIPTION_ID}/resourceGroups/${rg_name}/providers/Microsoft.Compute/virtualMachines/${vm_name}",
      "ports": [
        {
          "number": 22,
          "endTimeUtc": "${end_time_utc}Z",
          "allowedSourceAddressPrefix": "${current_ip}"
        }
      ]
    }
  ]
}
EOF
)
    
    # Request JIT access
    local jit_result
    if jit_result=$(az rest \
        --method POST \
        --uri "https://management.azure.com/subscriptions/${ARM_SUBSCRIPTION_ID}/resourceGroups/${rg_name}/providers/Microsoft.Security/locations/${location}/jitNetworkAccessPolicies/JIT-SSH-Policy-${vm_name}/initiate?api-version=2020-01-01" \
        --body "${jit_request}" \
        --headers "Content-Type=application/json" 2>&1); then
        
        # Check if response contains "Initiating" status
        if echo "${jit_result}" | grep -q "Initiating"; then
            print_success "JIT access request accepted for ${vm_name} (Status: Initiating)"
        else
            print_success "JIT access granted for ${vm_name}"
        fi
    else
        # Check if error is about existing request
        if echo "${jit_result}" | grep -qi "already.*exist\|conflict"; then
            print_warning "JIT access already active for ${vm_name} (continuing)"
        else
            print_error "Failed to request JIT access for ${vm_name}"
            print_error "Error details:"
            echo "${jit_result}"
            print_warning "Continuing without JIT access (NSG rules will still apply)"
            return 1
        fi
    fi
    
    # Wait for JIT access to propagate
    print_info "Waiting for JIT access to propagate (10 seconds)..."
    sleep 10
    
    print_success "JIT access configured successfully"
}
