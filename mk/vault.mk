VAULT_VERSION=0.28.0

.PHONY: vault-helm-repo vault-install

vault-helm-repo: ## Add and update vault Helm repositories
	helm repo add hashicorp https://helm.releases.hashicorp.com
	helm repo update

vault-install: vault-helm-repo ## Install HashiCorp Vault on Cluster (Usage: make vault-install CLUSTER=1)
	helm upgrade --install vault hashicorp/vault \
		--version ${VAULT_VERSION} \
		--namespace vault --create-namespace \
		--kube-context $(KUBECONTEXT) \
		-f flux/paas/base/vault/00_vault-init-values.yaml

vault-install-%: ## Install HashiCorp Vault by Cluster ID (Shorthand: make vault-install-1)
	$(MAKE) vault-install CLUSTER=$*
