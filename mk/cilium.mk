CILIUM_HELM_VERSION=1.19.1
GATEWAY_API_VERSION=1.3.0

.PHONY: cilium-helm-repo install-gateway-api-crd cilium-init

#-- manage cilium tasks
cilium-helm-repo: ## Add Cilium helm repository
	helm repo add cilium https://helm.cilium.io/
	helm repo update

#-- Install Gateway API CRD
install-gateway-api-crd: ## Install GatewayAPI CRD on Cluster (Usage: make install-gateway-api-crd CLUSTER=1)
	kubectl apply -f \
		https://github.com/kubernetes-sigs/gateway-api/releases/download/v${GATEWAY_API_VERSION}/standard-install.yaml \
		--context $(KUBECONTEXT)

#-- Init Cilium
cilium-init: install-gateway-api-crd ## Init Cilium on Cluster (Usage: make cilium-init CLUSTER=1)
	./scripts/cilium-cert-gen.sh $(KUBECONTEXT) && \
	helm upgrade --install kube-system-cilium cilium/cilium \
		--version ${CILIUM_HELM_VERSION} \
		--namespace kube-system \
		--kube-context $(KUBECONTEXT) \
		-f $(CILIUM_INIT_DIR)/00_init-values.yaml \
		--wait && \
	kubectl apply -f $(CILIUM_INIT_DIR)/L2Announcement.yaml --context $(KUBECONTEXT) && \
	kubectl apply -f $(CILIUM_INIT_DIR)/LBIPPool.yaml --context $(KUBECONTEXT) && \
	kubectl apply -f $(CILIUM_INIT_DIR)/gateway.yaml --context $(KUBECONTEXT) && \
	kubectl apply -f $(CILIUM_INIT_DIR)/gatewayClass.yaml --context $(KUBECONTEXT) && \
	kubectl apply -f $(CILIUM_INIT_DIR)/httpRoute_HubbleUI.yaml --context $(KUBECONTEXT)

#-- Multi-Cluster Mesh (Cilium ClusterMesh)
cilium-clustermesh-enable: ## Enable Cilium ClusterMesh (Usage: make clustermesh-enable CLUSTER=1)
	cilium clustermesh enable --context $(KUBECONTEXT)

cilium-clustermesh-connect: ## Connect two clusters (Usage: make clustermesh-connect CLUSTER_A=1 CLUSTER_B=2)
	cilium clustermesh connect --context kind-cluster-home-$(CLUSTER_A) --destination-context kind-cluster-home-$(CLUSTER_B)

cilium-clustermesh-status: ## Check ClusterMesh status (Usage: make clustermesh-status CLUSTER=1)
	cilium clustermesh status --context $(KUBECONTEXT)

#-- Shorthands
cilium-init-%: ## Init Cilium by Cluster ID (Shorthand: make cilium-init-1, cilium-init-2)
	$(MAKE) cilium-init CLUSTER=$*
