.PHONY: docs-serve docs-build docs-apply

docs-serve: ## Serve MkDocs documentation server locally (http://127.0.0.1:8000)
	mkdocs serve

docs-build: ## Build MkDocs documentation to site/ directory
	mkdocs build

docs-apply: ## Apply MkDocs server manifests on Cluster (Usage: make docs-apply CLUSTER=1)
	kubectl apply -k flux/paas/base/docs/ --context $(KUBECONTEXT)

docs-apply-%: ## Apply MkDocs server by Cluster ID (Shorthand: make docs-apply-1)
	$(MAKE) docs-apply CLUSTER=$*
