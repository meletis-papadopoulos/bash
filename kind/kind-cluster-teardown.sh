#!/usr/bin/env bash
# Delete the Kind cluster and prune its Podman containers and node images
# Usage: ./kind-cluster-teardown.sh

export KIND_EXPERIMENTAL_PROVIDER=podman

# Colors
COLOR_RED='\033[0;31m'
COLOR_GREEN='\033[0;32m'
COLOR_CYAN='\033[0;36m'
COLOR_RESET='\033[0m'

# Output helpers
step() {
    echo -e "${COLOR_RED}$*${COLOR_RESET}"
}

note() {
    echo -e "${COLOR_CYAN}$*${COLOR_RESET}"
}

success() {
    echo -e "${COLOR_GREEN}$*${COLOR_RESET}"
}

# Discovery helpers
list_kind_containers() {
    podman ps -a --filter "name=kind-" --format "{{.Names}}" 2>/dev/null
}

list_node_image_ids() {
    podman image ls --format "{{.Repository}} {{.ID}}" 2>/dev/null \
        | awk '/kindest\/node/{print $2}' \
        | sort -u
}

# Cleanup steps
delete_cluster() {
    step "Deleting Kind cluster..."
    if kind get clusters 2>/dev/null | grep -qx kind; then
        kind delete cluster
        echo "Cluster deleted"
    else
        echo "No cluster found"
    fi
}

remove_kind_containers() {
    step "Removing leftover Kind containers..."
    local container
    for container in $(list_kind_containers); do
        if podman rm -f "$container"; then
            echo "Removed container: $container"
        fi
    done
}

remove_node_images() {
    step "Removing Kind node images..."
    local id
    for id in $(list_node_image_ids); do
        if podman rmi -f "$id"; then
            echo "Removed image: $id"
        fi
    done
}

prune_dangling_images() {
    step "Removing dangling images..."
    podman image prune -f 2>/dev/null || true
}

show_state() {
    note "Current state:"
    echo "Containers:"
    podman ps -a
    echo
    echo "Images:"
    podman image ls
}

# Run
delete_cluster
remove_kind_containers
remove_node_images
prune_dangling_images
show_state
success "Cleanup complete!"
