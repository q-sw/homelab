CERT_MANAGER_VERSION=v1.21.1

.PHONY: cert-manager-helm-repo cert-manager-install

cert-manager-helm-repo: ## Add and update cert-manager helm repo
	helm repo add jetstack https://charts.jetstack.io
	helm repo update

cert-manager-install: cert-manager-helm-repo ## Install cert-manager on Cluster (Usage: make cert-manager-install CLUSTER=1)
	helm upgrade --install cert-manager jetstack/cert-manager \
		--version ${CERT_MANAGER_VERSION} \
		--namespace cert-manager --create-namespace \
		--kube-context $(KUBECONTEXT) \
		-f flux/paas/base/cert-manager/00_certmanager-init-values.yaml --wait

cert-manager-install-%: ## Install cert-manager by Cluster ID (Shorthand: make cert-manager-install-1)
	$(MAKE) cert-manager-install CLUSTER=$*
