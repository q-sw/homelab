RELOADER_HELM_VERSION=2.2.16

.PHONY: reloader-helm-repo reloader-install

reloader-helm-repo: ## Add and update Stakater Reloader Helm repository
	helm repo add stakater https://stakater.github.io/stakater-charts
	helm repo update

reloader-install: reloader-helm-repo ## Install Stakater Reloader on Cluster (Usage: make reloader-install CLUSTER=1)
	helm upgrade --install reloader stakater/reloader \
		--namespace reloader \
		--create-namespace \
		--version ${RELOADER_HELM_VERSION} \
		-f flux/iaas/base/reloader/00_reloader-init-values.yaml \
		--kube-context $(KUBECONTEXT) \
		--wait

reloader-install-%: ## Install Reloader by Cluster ID (Shorthand: make reloader-install-1)
	$(MAKE) reloader-install CLUSTER=$*
