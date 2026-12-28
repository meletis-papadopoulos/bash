#!/usr/bin/env bash
# Provision a 3-node kube-proxy-free Kind cluster on Podman with Cilium and Hubble
# Usage: ./kind-cluster-setup.sh

set -euo pipefail
export KIND_EXPERIMENTAL_PROVIDER=podman

# Configuration
CILIUM_VERSION="1.19.6"

# Colors
COLOR_GREEN='\033[0;32m'
COLOR_CYAN='\033[0;36m'
COLOR_YELLOW='\033[1;33m'
COLOR_RESET='\033[0m'

# Output helpers
info() {
    echo -e "${COLOR_GREEN}$*${COLOR_RESET}"
}

note() {
    echo -e "${COLOR_CYAN}$*${COLOR_RESET}"
}

warn() {
    echo -e "${COLOR_YELLOW}$*${COLOR_RESET}"
}

# Preflight
preflight() {
    info "Preflight checks..."
    local required_tool
    for required_tool in kind podman kubectl helm; do
        if ! command -v "$required_tool" >/dev/null 2>&1; then
            warn "Missing required tool: $required_tool. Install it and re-run."
            exit 1
        fi
    done
    if ! podman info >/dev/null 2>&1; then
        warn "Podman is not reachable. Start it (podman machine start) and re-run."
        exit 1
    fi
    if kind get clusters 2>/dev/null | grep -qx kind; then
        warn "Kind cluster 'kind' already exists. Run ./kind-cluster-teardown.sh first."
        exit 1
    fi
}

# Provision cluster
create_cluster() {
    info "Creating Kind cluster..."
    kind create cluster --config=- <<EOF
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
networking:
  disableDefaultCNI: true
  kubeProxyMode: none
nodes:
  - role: control-plane
  - role: worker
  - role: worker
EOF
}

raise_pids_limit() {
    info "Raising pids limit on Kind nodes..."
    local node
    for node in $(kind get nodes); do
        podman update --pids-limit=-1 "$node"
        echo "pids limit removed: $node"
    done
}

# Install Cilium
install_cilium() {
    info "Installing Cilium + Hubble..."
    helm repo add cilium https://helm.cilium.io/ --force-update >/dev/null
    helm repo update cilium >/dev/null
    helm install cilium cilium/cilium \
        --version "$CILIUM_VERSION" \
        --namespace kube-system \
        --set kubeProxyReplacement=true \
        --set k8sServiceHost=kind-control-plane \
        --set k8sServicePort=6443 \
        --set hubble.enabled=true \
        --set hubble.relay.enabled=true \
        --set hubble.ui.enabled=true
    kubectl -n kube-system rollout status ds/cilium --timeout=600s
    kubectl -n kube-system rollout status deploy/cilium-operator --timeout=300s
}

wait_for_nodes() {
    warn "Waiting for nodes to be Ready..."
    kubectl wait --for=condition=Ready nodes --all --timeout=180s
}

# Verify
verify() {
    note "Verifying..."
    kubectl get nodes
    echo
    kubectl get pods -n kube-system -l app.kubernetes.io/part-of=cilium
    if command -v cilium >/dev/null 2>&1; then
        echo
        cilium status --wait || true
    fi
}

print_summary() {
    local elapsed="$((SECONDS / 60))m$((SECONDS % 60))s"
    info "Done! Total time: $elapsed"
    note "Hubble UI:   cilium hubble ui   (or kubectl port-forward -n kube-system svc/hubble-ui 12000:80)"
    note "Hubble CLI:  kubectl port-forward -n kube-system svc/hubble-relay 4245:80   then: hubble observe"
    note "Teardown:    ./kind-cluster-teardown.sh"
}

# Run
SECONDS=0
preflight
create_cluster
raise_pids_limit
install_cilium
wait_for_nodes
verify
print_summary
