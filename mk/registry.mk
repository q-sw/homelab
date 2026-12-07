#-- Offline Registry
setup-registry: ## Start local Docker registry for Kind (localhost:5001)
	docker compose -f clusters_definition/registry/docker-compose.yaml up -d

connect-registry: setup-registry ## Connect Kind cluster to local registry (Usage: make connect-registry CLUSTER=1 or 2)
	docker network connect "kind" "kind-registry" 2>/dev/null || true
	kubectl apply -f clusters_definition/registry/kind-local-registry.yaml --context $(KUBECONTEXT)

connect-registry-%: ## Connect Cluster by ID to local registry (Shorthand: make connect-registry-1)
	$(MAKE) connect-registry CLUSTER=$*

populate-registry: setup-registry ## Pull and mirror project images to local registry via skopeo
	./scripts/populate-registry.sh
