WOODPECKER_HELM_VERSION=3.7.1

.PHONY: woodpecker-helm-repo woodpecker-server-install woodpecker-agent-install woodpecker-install-all

woodpecker-helm-repo: ## Add and pull Woodpecker CI OCI Helm chart
	helm pull oci://ghcr.io/woodpecker-ci/helm/woodpecker --version ${WOODPECKER_HELM_VERSION}

woodpecker-server-install: ## Install Woodpecker CI Server on Cluster (Usage: make woodpecker-server-install CLUSTER=1)
	helm upgrade --install woodpecker-server oci://ghcr.io/woodpecker-ci/helm/woodpecker \
		--namespace woodpecker \
		--create-namespace \
		--version ${WOODPECKER_HELM_VERSION} \
		-f flux/paas/base/woodpecker/00_woodpecker-server-init-values.yaml \
		--kube-context $(KUBECONTEXT) \
		--wait

woodpecker-agent-install: ## Install Woodpecker CI Agent on Cluster (Usage: make woodpecker-agent-install CLUSTER=1)
	helm upgrade --install woodpecker-agent oci://ghcr.io/woodpecker-ci/helm/woodpecker \
		--namespace woodpecker \
		--create-namespace \
		--version ${WOODPECKER_HELM_VERSION} \
		-f flux/paas/base/woodpecker/00_woodpecker-agent-init-values.yaml \
		--kube-context $(KUBECONTEXT) \
		--wait

woodpecker-install-all: woodpecker-server-install woodpecker-agent-install ## Install Woodpecker Server and Agent on Cluster

woodpecker-install-%: ## Install Woodpecker Server & Agent by Cluster ID (Shorthand: make woodpecker-install-1)
	$(MAKE) woodpecker-install-all CLUSTER=$*
