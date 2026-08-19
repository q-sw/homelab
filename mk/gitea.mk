GITEA_HELM_VERSION=12.5.0

.PHONY: gitea-helm-repo gitea-init

gitea-helm-repo: ## Add Gitea helm repository
	helm repo add gitea-charts https://dl.gitea.com/charts/ && \
	helm repo update

#-- Init Gitea
gitea-init: ## Init Gitea on Cluster (Usage: make gitea-init CLUSTER=1)
	helm upgrade --install gitea gitea-charts/gitea \
		--namespace gitea \
		--create-namespace \
		--version ${GITEA_HELM_VERSION} \
		-f flux/paas/base/gitea/00_gitea-init-values.yaml \
		--kube-context $(KUBECONTEXT) \
		--wait && \
	kubectl apply -f flux/paas/base/gitea/httpRoute.yaml --context $(KUBECONTEXT)

gitea-init-%: ## Init Gitea by Cluster ID (Shorthand: make gitea-init-1)
	$(MAKE) gitea-init CLUSTER=$*
