#-- Bare-metal NixOS Server & Colmena Management
SERVER_NODE ?= homelab-node-01
SERVER_IP ?= 192.168.1.50
SERVER_USER ?= qsw
SERVER_INSTALL_TARGET ?= root@$(SERVER_IP)
BAREMETAL_CONTEXT ?= homelab-baremetal
BAREMETAL_KUBECONFIG ?= $(HOME)/.kube/homelab-baremetal.yaml
BAREMETAL_BRANCH ?= main

.PHONY: server-eval server-lint server-install server-apply server-kubeconfig baremetal-cilium-init baremetal-external-dns-setup baremetal-gitea-init baremetal-flux-bootstrap

server-eval: ## Évalue les configurations NixOS et Colmena du serveur physique sans build
	nix flake check --no-build
	nix eval .#nixosConfigurations.$(SERVER_NODE).config.system.build.toplevel.drvPath --raw && echo ""
	nix eval .#colmenaHive.nodes.$(SERVER_NODE).config.system.build.toplevel.drvPath --raw && echo ""

server-lint: ## Valide le code Nix (nixfmt, statix, deadnix)
	git ls-files '*.nix' | xargs nixfmt --check
	statix check .
	deadnix -L -f .

server-install: ## Installe NixOS + Disko sur un serveur vierge via nixos-anywhere (Usage: make server-install SERVER_INSTALL_TARGET=root@<IP_LIVE>)
	nixos-anywhere --flake .#$(SERVER_NODE) $(SERVER_INSTALL_TARGET)

server-apply: ## Applique la configuration Day-2 via Colmena (Usage: make server-apply SERVER_NODE=homelab-node-01)
	colmena apply --on $(SERVER_NODE)

server-kubeconfig: ## Récupère le kubeconfig k3s du serveur physique vers $(BAREMETAL_KUBECONFIG)
	@mkdir -p $(dir $(BAREMETAL_KUBECONFIG))
	ssh $(SERVER_USER)@$(SERVER_IP) "cat /etc/rancher/k3s/k3s.yaml" \
		| sed -e "s/127\.0\.0\.1/$(SERVER_IP)/g" -e "s/default/$(BAREMETAL_CONTEXT)/g" \
		> $(BAREMETAL_KUBECONFIG)
	chmod 600 $(BAREMETAL_KUBECONFIG)
	@echo "Kubeconfig enregistré dans $(BAREMETAL_KUBECONFIG) (contexte: $(BAREMETAL_CONTEXT))"

baremetal-cilium-init: ## Initialise Gateway API + Cilium sur le serveur bare-metal
	KUBECONFIG=$(BAREMETAL_KUBECONFIG) $(MAKE) cilium-helm-repo cilium-init \
		KUBECONTEXT=$(BAREMETAL_CONTEXT) \
		CILIUM_OVERLAY_DIR=flux/iaas/overlays/baremetal/cilium

baremetal-external-dns-setup: ## Déploie etcd, CoreDNS (192.168.1.202) et ExternalDNS sur le serveur bare-metal
	KUBECONFIG=$(BAREMETAL_KUBECONFIG) $(MAKE) helm-repo-dns external-dns-init-etcd \
		KUBECONTEXT=$(BAREMETAL_CONTEXT)
	KUBECONFIG=$(BAREMETAL_KUBECONFIG) helm upgrade --install coredns coredns/coredns \
		--version $(COREDNS_VERSION) \
		--namespace external-dns --create-namespace \
		--kube-context $(BAREMETAL_CONTEXT) \
		-f flux/iaas/base/external-dns/00_coredns-init-values.yaml \
		-f flux/iaas/overlays/baremetal/external-dns/coredns-values-baremetal.yaml \
		--wait
	KUBECONFIG=$(BAREMETAL_KUBECONFIG) $(MAKE) external-dns-init-external-dns \
		KUBECONTEXT=$(BAREMETAL_CONTEXT)

baremetal-gitea-init: ## Déploie Gitea sur le serveur bare-metal
	KUBECONFIG=$(BAREMETAL_KUBECONFIG) $(MAKE) gitea-helm-repo gitea-init \
		KUBECONTEXT=$(BAREMETAL_CONTEXT)

baremetal-flux-bootstrap: ## Bootstrap FluxCD sur le serveur bare-metal (overlay flux/clusters/baremetal)
	KUBECONFIG=$(BAREMETAL_KUBECONFIG) flux bootstrap git \
		--url=http://$(GITEA_URL)/$(GITEA_ACCOUNT)/$(REPO_NAME).git \
		--username=$(GITEA_ACCOUNT) \
		--password=$(GITEA_PASSWORD) \
		--token-auth=true \
		--branch=$(BAREMETAL_BRANCH) \
		--path=flux/clusters/baremetal \
		--allow-insecure-http=true \
		--context $(BAREMETAL_CONTEXT)
