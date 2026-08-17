EXTERNAL_DNS_VERSION=1.15.0
COREDNS_VERSION=1.45.2

.PHONY: helm-repo-dns
helm-repo-dns: ## Add DNS related helm repositories
	helm repo add external-dns https://kubernetes-sigs.github.io/external-dns/
	helm repo add coredns https://coredns.github.io/helm
	helm repo update

external-dns-init-etcd-cluster-1: ## Install etcd for DNS automation on Cluster 1
	kubectl apply -k init/external-dns/ --context kind-cluster-home-1

external-dns-init-coredns-cluster-1: helm-repo-dns ## Install CoreDNS on Cluster 1
	helm upgrade --install coredns coredns/coredns \
		--version ${COREDNS_VERSION} \
		--namespace external-dns --create-namespace \
		--kube-context kind-cluster-home-1 \
		-f init/external-dns/00_coredns-init-values.yaml --wait

external-dns-init-external-dns-cluster-1: helm-repo-dns ## Install ExternalDNS on Cluster 1
	helm upgrade --install external-dns external-dns/external-dns \
		--version ${EXTERNAL_DNS_VERSION} \
		--namespace external-dns --create-namespace \
		--kube-context kind-cluster-home-1 \
		-f init/external-dns/00_externaldns-init-values.yaml --wait

external-dns-setup-cluster-1: external-dns-init-etcd-cluster-1 external-dns-init-coredns-cluster-1 external-dns-init-external-dns-cluster-1 ## Install full DNS automation stack on Cluster 1
