CERT_MANAGER_VERSION=v1.21.1

cert-manager-helm-repo: ## Add and update cert-manager helm repo
	helm repo add jetstack https://charts.jetstack.io
	helm repo update

cert-manager-install: cert-manager-helm-repo ## Install cert-manager
	helm upgrade --install cert-manager jetstack/cert-manager \
    	--version ${CERT_MANAGER_VERSION} \
    	--namespace cert-manager --create-namespace \
    	--kube-context kind-cluster-home-1 \
    	-f flux/paas/base/cert-manager/00_certmanager-init-values.yaml --wait
