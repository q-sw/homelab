#-- Dynamic Cluster Parameters (Default: CLUSTER=1)
CLUSTER ?= 1
CLUSTER_NAME := cluster-home-$(CLUSTER)
KUBECONTEXT := kind-$(CLUSTER_NAME)
KIND_CONFIG := ./clusters_definition/kind-cluster-$(CLUSTER).yaml
FLUX_PATH := flux/clusters/kind-cluster-$(CLUSTER)
CILIUM_OVERLAY_DIR := flux/iaas/overlays/kind-cluster-$(CLUSTER)/cilium
CILIUM_BASE_DIR := flux/iaas/base/cilium
GATEWAY_BASE_DIR := flux/iaas/base/gateway-api

#-- Include modular Makefiles
include mk/cilium.mk
include mk/external-dns.mk
include mk/reloader.mk
include mk/gitea.mk
include mk/cert-manager.mk
include mk/observability.mk
include mk/vault.mk
include mk/homer.mk
include mk/kyverno.mk
include mk/woodpecker.mk
include mk/docs.mk
include mk/server.mk

GITEA_URL=git.homelab.local
GITEA_ACCOUNT=gitea_admin
GITEA_PASSWORD=gitea_admin
REPO_NAME=home-lab

.PHONY: help default ensure-kind-network create-cluster delete-cluster setup-cluster flux-bootstrap sync-repo

help:
	@printf "\033[36m=====================================================================\033[0m\n"
	@printf "\033[36m 🚀 Homelab Multi-Cluster Makefile - Targets & Commands \033[0m\n"
	@printf "\033[36m=====================================================================\033[0m\n"
	@grep -h -E '^[1-9a-zA-Z_-]+:.*?## .*$$|(^#--)' $(MAKEFILE_LIST) \
		| awk 'BEGIN {FS = ":.*?## "}; {printf "\033[32m %-43s\033[0m %s\n", $$1, $$2}' \
		| sed -e 's/\[32m #-- /[33m/'

default: help

#-- Cluster Management (Generic: CLUSTER=1, 2, 3...)
KIND_SUBNET ?= 172.18.0.0/16
KIND_GATEWAY ?= 172.18.0.1

ensure-kind-network: ## Ensure Docker 'kind' network uses subnet 172.18.0.0/16
	@if ! docker network inspect kind >/dev/null 2>&1; then \
		echo "Creating Docker network 'kind' ($(KIND_SUBNET))..."; \
		docker network create --driver=bridge --subnet=$(KIND_SUBNET) --gateway=$(KIND_GATEWAY) kind; \
	elif ! docker network inspect kind --format '{{range .IPAM.Config}}{{.Subnet}} {{end}}' | grep -q "$(KIND_SUBNET)"; then \
		echo "Docker network 'kind' does not use $(KIND_SUBNET), recreating it..."; \
		docker network rm kind || (echo "Error: remove existing Kind clusters before recreating the 'kind' network." && exit 1); \
		docker network create --driver=bridge --subnet=$(KIND_SUBNET) --gateway=$(KIND_GATEWAY) kind; \
	fi

create-cluster: ensure-kind-network ## Create Kind Cluster (Usage: make create-cluster CLUSTER=1 or 2)
	kind create cluster --name $(CLUSTER_NAME) --config $(KIND_CONFIG)

delete-cluster: ## Delete Kind Cluster (Usage: make delete-cluster CLUSTER=1 or 2)
	kind delete cluster --name $(CLUSTER_NAME)

#-- Shorthand Cluster Targets (Pattern Rules)
create-cluster-%: ## Create Cluster by ID (Shorthand: make create-cluster-1, create-cluster-2)
	$(MAKE) create-cluster CLUSTER=$*

delete-cluster-%: ## Delete Cluster by ID (Shorthand: make delete-cluster-1, delete-cluster-2)
	$(MAKE) delete-cluster CLUSTER=$*

#-- Full Cluster Bootstrap (Cluster -> Cilium -> DNS -> Gitea -> Sync -> FluxCD)
setup-cluster: ## Full cluster setup up to FluxCD bootstrap (Usage: make setup-cluster CLUSTER=1)
	$(MAKE) create-cluster CLUSTER=$(CLUSTER)
	$(MAKE) cilium-init CLUSTER=$(CLUSTER)
	$(MAKE) external-dns-setup CLUSTER=$(CLUSTER)
	$(MAKE) gitea-init CLUSTER=$(CLUSTER)
	@echo "Waiting for Gitea to be reachable at http://$(GITEA_URL)..."
	@until curl -sf -o /dev/null "http://$(GITEA_URL)/"; do \
		sleep 3; \
	done
	$(MAKE) sync-repo
	$(MAKE) flux-bootstrap CLUSTER=$(CLUSTER)

setup-cluster-%: ## Full cluster setup by Cluster ID (Shorthand: make setup-cluster-1)
	$(MAKE) setup-cluster CLUSTER=$*

#-- FluxCD GitOps Bootstrap
flux-bootstrap: ## Bootstrap FluxCD on Cluster (Usage: make flux-bootstrap CLUSTER=1 or 2)
	flux bootstrap git --url=http://${GITEA_URL}/${GITEA_ACCOUNT}/${REPO_NAME}.git \
		--username=${GITEA_ACCOUNT} \
		--password=${GITEA_PASSWORD} \
		--token-auth=true \
		--branch=main \
		--path=$(FLUX_PATH) \
		--allow-insecure-http=true \
		--context $(KUBECONTEXT)

flux-bootstrap-%: ## Bootstrap FluxCD by Cluster ID (Shorthand: make flux-bootstrap-1)
	$(MAKE) flux-bootstrap CLUSTER=$*

flux-install-ui: ## Install FluxCD UI (Radar) on current cluster
	helm repo add skyhook https://skyhook-io.github.io/helm-charts
	helm repo update skyhook
	helm upgrade --install radar skyhook/radar \
		--namespace radar --create-namespace \
		--kube-context $(KUBECONTEXT) \
		-f flux/paas/base/radar/00_radar-init-values.yaml \
		--wait



#-- Tools
sync-repo: ## Synchronise repo to Gitea
	./scripts/sync-repo.sh
