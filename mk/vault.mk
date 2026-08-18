VAULT_VERSION=0.34.1
vault-helm-repo: ## Add and update vault Helm repositories
	helm repo add hashicorp https://helm.releases.hashicorp.com
	helm repo update

vault-install: vault-helm-repo ## Install vault
	kubectl apply -f flux/paas/base/vault/rbac.yaml && \
	helm upgrade --install vault hashicorp/vault \
		--version ${VAULT_VERSION} \
		--namespace vault --create-namespace \
		--kube-context kind-cluster-home-1 \
		-f flux/paas/base/vault/00_vault-init-values.yaml \
		--wait
