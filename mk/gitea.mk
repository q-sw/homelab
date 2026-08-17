 #-- Manage Gitea tasks
GITEA_HELM_VERSION=12.5.0

gitea-helm-repo: ## Add Gitea helm repository
	helm repo add gitea-charts https://dl.gitea.com/charts/ &&\
  helm repo update

#-- Init Gitea
gitea-init-cluster-1: ## Init Gitea on Cluster1
	helm upgrade --install gitea gitea-charts/gitea \
		--namespace gitea \
		--create-namespace \
		--version ${GITEA_HELM_VERSION} \
		-f init/gitea/00_gitea-init-values.yaml \
		--kube-context kind-cluster-home-1 \
		--wait && \
		kubectl apply -f init/gitea/httpRoute.yaml --context kind-cluster-home-1
