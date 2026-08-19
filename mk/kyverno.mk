KYVERNO_HELM_VERSION=3.8.2

.PHONY: kyverno-helm-repo kyverno-install

kyverno-helm-repo: ## Add and update Kyverno Helm repository
	helm repo add kyverno https://kyverno.github.io/kyverno/
	helm repo update

kyverno-install: kyverno-helm-repo ## Install Kyverno with monitoring on Cluster (Usage: make kyverno-install CLUSTER=1)
	helm upgrade --install kyverno kyverno/kyverno \
		--namespace kyverno \
		--create-namespace \
		--version ${KYVERNO_HELM_VERSION} \
		-f flux/paas/base/kyverno/00_kyverno-init-values.yaml \
		--kube-context $(KUBECONTEXT) \
		--wait

kyverno-install-%: ## Install Kyverno by Cluster ID (Shorthand: make kyverno-install-1)
	$(MAKE) kyverno-install CLUSTER=$*
