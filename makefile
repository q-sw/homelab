include mk/cilium.mk
include mk/external-dns.mk
include mk/gitea.mk
include mk/cert-manager.mk
include mk/observability.mk
include mk/vault.mk
include mk/homer.mk

GITEA_URL=git.homelab.local
GITEA_ACCOUNT=gitea_admin
GITEA_PASSWORD=gitea_admin
REPO_NAME=home-lab

help:
	@printf "Available targets:\n"
	@grep -E '^[1-9a-zA-Z_-]+:.*?## .*$$|(^#--)' $(MAKEFILE_LIST) \
		| awk 'BEGIN {FS = ":.*?## "}; {printf "\033[32m %-43s\033[0m %s\n", $$1, $$2}' \
		| sed -e 's/\[32m #-- /[33m/'

default: help

#-- Cluster 1 tasks
create-cluster-1: ## Create Kind Cluster 1
	kind create cluster --config ./clusters_definition/kind-cluster-1.yaml

delete-cluster-1: ## Delete Kind Cluster 1
	kind delete clusters cluster-home-1

##-- FluxCD

flux-bootstrap-cluster-1: ##Bootstrap fluxCD on cluster 1
	flux bootstrap git --url=http://${GITEA_URL}/${GITEA_ACCOUNT}/${REPO_NAME}.git \
		--username=${GITEA_ACCOUNT} \
		--password=${GITEA_PASSWORD} \
		--token-auth=true \
        --branch=main \
        --path=flux/clusters/kind-cluster-1 \
        --allow-insecure-http=true \
        --context kind-cluster-home-1

flux-install-ui: ##Install FluxCD UI (radar)
	helm repo add skyhook https://skyhook-io.github.io/helm-charts
	helm repo update skyhook
	helm upgrade --install radar skyhook/radar \
		--namespace radar --create-namespace \
		-f flux/paas/base/radar/00_radar-init-values.yaml \
		--wait

##-- Tools
sync-repo: ## Synchronise repo to Gitea
	./scripts/sync-repo.sh
