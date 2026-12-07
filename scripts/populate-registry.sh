#!/usr/bin/env bash
# populate-registry.sh
# Uses skopeo to copy images directly to the local registry for offline use.

set -euo pipefail

REGISTRY="${REGISTRY:-localhost:5001}"

# List of images used in the homelab clusters for offline registry population
IMAGES=(
    # --- Kind & Kubernetes Core ---
    "kindest/node:v1.34.0"
    "registry.k8s.io/kube-apiserver:v1.34.0"
    "registry.k8s.io/kube-controller-manager:v1.34.0"
    "registry.k8s.io/kube-scheduler:v1.34.0"
    "registry.k8s.io/kube-proxy:v1.34.0"
    "registry.k8s.io/etcd:3.6.4-0"
    "registry.k8s.io/pause:3.10"
    "registry.k8s.io/coredns/coredns:v1.12.1"
    "coredns/coredns:1.13.1"
    "kindest/local-path-provisioner:v20250214-acbabc1a"

    # --- Infrastructure & Networking ---
    "quay.io/cilium/cilium:v1.19.1"
    "quay.io/cilium/operator-generic:v1.19.1"
    "quay.io/cilium/hubble-relay:v1.19.1"
    "quay.io/cilium/hubble-ui:v0.13.3"
    "quay.io/cilium/hubble-ui-backend:v0.13.3"
    "quay.io/cilium/cilium-envoy:v1.35.9-1770979049-232ed4a26881e4ab4f766f251f258ed424fff663"
    "quay.io/cilium/certgen:v0.3.2"
    "quay.io/cilium/clustermesh-apiserver:v1.19.1"
    "registry.k8s.io/external-dns/external-dns:v0.15.0"
    "quay.io/coreos/etcd:v3.5.12"

    # --- Cert-Manager ---
    "quay.io/jetstack/cert-manager-cainjector:v1.20.0"
    "quay.io/jetstack/cert-manager-controller:v1.20.0"
    "quay.io/jetstack/cert-manager-webhook:v1.20.0"

    # --- Observability (Grafana Stack) ---
    "grafana/alloy:v1.16.0"
    "grafana/grafana:12.4.1"
    "grafana/loki:3.6.7"
    "grafana/loki-canary:3.6.7"
    "grafana/tempo:2.9.0"
    "registry.k8s.io/metrics-server/metrics-server:v0.8.0"
    "kiwigrid/k8s-sidecar:2.5.0"
    "quay.io/prometheus/prometheus:v3.10.0"
    "quay.io/prometheus/alertmanager:v0.31.1"
    "quay.io/prometheus/node-exporter:v1.10.2"
    "quay.io/prometheus-operator/prometheus-operator:v0.89.0"
    "quay.io/prometheus-operator/prometheus-config-reloader:v0.89.0"
    "quay.io/prometheus-operator/prometheus-config-reloader:v0.81.0"
    "registry.k8s.io/kube-state-metrics/kube-state-metrics:v2.18.0"
    "quay.io/brancz/kube-rbac-proxy:v0.20.0"
    "memcached:1.6.39-alpine"
    "prom/memcached-exporter:v0.15.4"

    # --- Gitea & Utils ---
    "gitea/gitea:1.21"
    "docker.gitea.com/gitea:1.25.4-rootless"
    "nginxinc/nginx-unprivileged:1.29-alpine"

    # --- Homer ---
    "b4bz/homer:latest"

    # --- FluxCD ---
    "ghcr.io/fluxcd/source-controller:v1.9.4"
    "ghcr.io/fluxcd/kustomize-controller:v1.9.4"
    "ghcr.io/fluxcd/helm-controller:v1.6.3"
    "ghcr.io/fluxcd/notification-controller:v1.9.3"

    # --- Reloader ---
    "ghcr.io/stakater/reloader:v1.4.0"

    # --- Vault ---
    "hashicorp/vault:1.16.1"
    "hashicorp/vault-k8s:1.4.1"
    "alpine/k8s:1.28.2"

    # --- Woodpecker CI ---
    "woodpeckerci/woodpecker-server:v3.7.1"
    "woodpeckerci/woodpecker-agent:v3.7.1"

    # --- Tofu Controller ---
    "ghcr.io/flux-iac/tofu-controller:v0.16.0-rc.4"
    "ghcr.io/flux-iac/tf-runner:v0.16.0-rc.4"

    # --- Radar ---
    "ghcr.io/skyhook-io/radar:v1.10.0"
)

echo "Starting population of local registry at $REGISTRY using skopeo..."

for IMAGE in "${IMAGES[@]}"; do
    echo "--------------------------------------------------------"

    # Handle images without registry prefix (default to docker.io for Skopeo)
    SOURCE_IMAGE="$IMAGE"
    if [[ "$IMAGE" != *"/"* ]] || { [[ "$IMAGE" == *"/"* ]] && [[ "$IMAGE" != *"."* ]] && [[ "$IMAGE" != "localhost"* ]]; }; then
        SOURCE_IMAGE="docker.io/$IMAGE"
    fi

    echo "Copying $SOURCE_IMAGE to $REGISTRY/$IMAGE..."

    # --dest-tls-verify=false is needed as our local registry is HTTP
    # --insecure-policy is needed to bypass trust policy checks
    if ! skopeo copy --insecure-policy "docker://$SOURCE_IMAGE" "docker://$REGISTRY/$IMAGE" --dest-tls-verify=false; then
        echo "Failed to copy $IMAGE, continuing..."
    fi
done

echo "--------------------------------------------------------"
echo "Registry population completed successfully."
