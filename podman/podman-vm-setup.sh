#!/usr/bin/env bash
# Recreate the rootful Podman machine that backs the Kind cluster
# Usage: ./podman-vm-setup.sh

set -uo pipefail

# Configuration
VM_NAME="podman-machine-default"
CPUS="4"
MEMORY_MB="16384"
DISK_GB="30"

# Colors
COLOR_RED='\033[0;31m'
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

error() {
    echo -e "${COLOR_RED}$*${COLOR_RESET}" >&2
}

# VM helpers
vm_exists() {
    podman machine list --format '{{.Name}}' 2>/dev/null | grep -q "$VM_NAME"
}

remove_existing_vm() {
    if vm_exists; then
        info "Stopping and removing existing $VM_NAME..."
        podman machine stop "$VM_NAME" 2>/dev/null
        podman machine rm "$VM_NAME" --force
    else
        info "No existing VM found, creating fresh."
    fi
}

create_vm() {
    info "Creating $VM_NAME (CPUs=$CPUS, Memory=${MEMORY_MB}MB, Disk=${DISK_GB}GB, rootful)..."
    podman machine init "$VM_NAME" \
        --cpus "$CPUS" \
        --memory "$MEMORY_MB" \
        --disk-size "$DISK_GB" \
        --user-mode-networking=true \
        --rootful
}

start_vm() {
    success "VM created, starting..."
    podman machine start "$VM_NAME"
    success "Podman VM ready"
    podman machine list
}

# Run
info "Recreate Podman VM"
remove_existing_vm
if create_vm; then
    start_vm
else
    error "Failed to create VM."
    exit 1
fi
