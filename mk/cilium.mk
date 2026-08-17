CILIUM_HELM_VERSION=1.19.1
GATEWAY_API_VERSION=1.3.0

#-- manage cilium tasks
cilium-helm-repo: ## Add Cilium helm repository
	helm repo add cilium https://helm.cilium.io/
	helm repo update

#-- Install Gateway API CRD
install-gateway-api-crd-cluster-1: ## Install GatewayAPI CRD on Cluster 1
	 kubectl apply -f \
	 	https://github.com/kubernetes-sigs/gateway-api/releases/download/v${GATEWAY_API_VERSION}/standard-install.yaml \
	 	--context kind-cluster-home-1


#-- Init Ciliium
cilium-init-cluster-1: install-gateway-api-crd-cluster-1 ## Init Cilium on Cluster 1
	./scripts/cilium-cert-gen.sh kind-cluster-home-1 && \
	helm upgrade --install kube-system-cilium cilium/cilium \
		--version ${CILIUM_HELM_VERSION} \
		--namespace kube-system \
		--kube-context kind-cluster-home-1 \
		-f init/cilium/cluster-1/00_init-values.yaml \
		--wait && \
		kubectl apply -f init/cilium/cluster-1/L2Announcement.yaml --context kind-cluster-home-1 && \
		kubectl apply -f init/cilium/cluster-1/LBIPPool.yaml --context kind-cluster-home-1 && \
		kubectl apply -f init/cilium/cluster-1/gateway.yaml --context kind-cluster-home-1 && \
		kubectl apply -f init/cilium/cluster-1/gatewayClass.yaml --context kind-cluster-home-1 && \
		kubectl apply -f init/cilium/cluster-1/httpRoute_HubbleUI.yaml --context kind-cluster-home-1
