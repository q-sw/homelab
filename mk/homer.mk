.PHONY: homer-apply

homer-apply: ## Apply homer dashboard manifests on Cluster (Usage: make homer-apply CLUSTER=1)
	kubectl apply -k flux/paas/base/homer --context $(KUBECONTEXT)

homer-apply-%: ## Apply homer dashboard manifests by Cluster ID (Shorthand: make homer-apply-1)
	$(MAKE) homer-apply CLUSTER=$*
