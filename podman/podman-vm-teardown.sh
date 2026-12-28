#!/usr/bin/env bash
# Stop and remove the Podman machine that backs Kind
# Usage: ./podman-vm-teardown.sh

# Configuration
VM_NAME="podman-machine-default"

# Colors
COLOR_GREEN='\033[0;32m'
COLOR_CYAN='\033[0;36m'
COLOR_RESET='\033[0m'

# Output helpers
info() {
    echo -e "${COLOR_CYAN}$*${COLOR_RESET}"
}

success() {
    echo -e "${COLOR_GREEN}$*${COLOR_RESET}"
}

# VM helpers
vm_exists() {
    podman machine list --format '{{.Name}}' 2>/dev/null | grep -q "$VM_NAME"
}

remove_vm() {
    info "Stopping and removing $VM_NAME..."
    podman machine stop "$VM_NAME" 2>/dev/null
    podman machine rm "$VM_NAME" --force
    success "Podman VM deleted"
}

# Run
info "Delete Podman VM"
if vm_exists; then
    remove_vm
else
    info "No $VM_NAME found, nothing to do."
fi
