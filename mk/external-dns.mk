EXTERNAL_DNS_VERSION=1.15.0
COREDNS_VERSION=1.45.2

.PHONY: helm-repo-dns external-dns-init-etcd external-dns-init-coredns external-dns-init-external-dns external-dns-setup

helm-repo-dns: ## Add DNS related helm repositories
	helm repo add external-dns https://kubernetes-sigs.github.io/external-dns/
	helm repo add coredns https://coredns.github.io/helm
	helm repo update

external-dns-init-etcd: ## Install etcd for DNS automation on Cluster (Usage: make external-dns-init-etcd CLUSTER=1)
	kubectl apply \
		-f flux/iaas/base/external-dns/ns.yaml \
		-f flux/iaas/base/external-dns/service-etcd.yaml \
		-f flux/iaas/base/external-dns/statefulset-etcd.yaml \
		--context $(KUBECONTEXT)

external-dns-init-coredns: helm-repo-dns ## Install CoreDNS on Cluster (Usage: make external-dns-init-coredns CLUSTER=1)
	helm upgrade --install coredns coredns/coredns \
		--version ${COREDNS_VERSION} \
		--namespace external-dns --create-namespace \
		--kube-context $(KUBECONTEXT) \
		-f flux/iaas/base/external-dns/00_coredns-init-values.yaml --wait

external-dns-init-external-dns: helm-repo-dns ## Install ExternalDNS on Cluster (Usage: make external-dns-init-external-dns CLUSTER=1)
	helm upgrade --install external-dns external-dns/external-dns \
		--version ${EXTERNAL_DNS_VERSION} \
		--namespace external-dns --create-namespace \
		--kube-context $(KUBECONTEXT) \
		-f flux/iaas/base/external-dns/00_externaldns-init-values.yaml --wait

external-dns-setup: external-dns-init-etcd external-dns-init-coredns external-dns-init-external-dns ## Install full DNS automation stack on Cluster (Usage: make external-dns-setup CLUSTER=1)

external-dns-setup-%: ## Install full DNS automation stack by Cluster ID (Shorthand: make external-dns-setup-1)
	$(MAKE) external-dns-setup CLUSTER=$*
