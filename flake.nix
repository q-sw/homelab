{
  description = "Homelab Kubernetes (Kind + Bare-metal NixOS / k3s / Cilium / FluxCD)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    colmena = {
      url = "github:zhaofengli/colmena";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-anywhere = {
      url = "github:nix-community/nixos-anywhere";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hardening = {
      url = "github:q-sw/system-hardening/v0.1.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      disko,
      sops-nix,
      colmena,
      nixos-anywhere,
      hardening,
    }:
    let
      serverSystem = "x86_64-linux";

      commonServerModules = [
        disko.nixosModules.disko
        sops-nix.nixosModules.sops
        hardening.nixosModules.k8s-node
        self.nixosModules.homelab
      ];
    in
    (flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;
          config = {
            allowUnfree = true;
            permittedInsecurePackages = [
              "python3.14-ecdsa-0.19.2"
            ];
          };
        };
      in
      {
        devShells = {
          default = pkgs.mkShell {
            buildInputs = with pkgs; [
              # Infrastructure as Code & Kubernetes
              terraform
              tflint
              kubernetes-helm
              kubectl
              jq
              cmake
              gnumake
              pre-commit
              markdownlint-cli
              gitleaks
              yamllint
              shellcheck
              fluxcd
              cilium-cli
              skopeo
              cfssl
              # NixOS bare-metal & secrets
              nixfmt
              statix
              deadnix
              sops
              age
              colmena.packages.${system}.colmena
              nixos-anywhere.packages.${system}.default
              # Documentation
              python3Packages.mkdocs
              python3Packages.mkdocs-material
              xdg-utils
              procps
            ];

            shellHook = ''
              echo "Running my homelab development environment"
              trap 'if [ -d site ]; then echo "Nettoyage du dossier site/..."; rm -rf site; fi' EXIT
              source <(kubectl completion bash)
              complete -o default -F __start_kubectl k
              if [ -d .git ] && [ ! -f .git/hooks/pre-commit ]; then
                echo "Install pre-commit hooks"
                pre-commit install
              fi
            '';
          };

          nixos = pkgs.mkShell {
            name = "homelab-nixos";
            packages = with pkgs; [
              git
              nixfmt
              statix
              deadnix
              sops
              age
              colmena.packages.${system}.colmena
              nixos-anywhere.packages.${system}.default
            ];
          };
        };

        formatter = pkgs.nixfmt;
      }
    ))
    // {
      # Modules NixOS réutilisables du homelab
      nixosModules.homelab = import ./nixos/modules;

      # Configuration NixOS bare-metal (consommée par nixos-anywhere Day-0)
      nixosConfigurations.homelab-node-01 = nixpkgs.lib.nixosSystem {
        system = serverSystem;
        modules = commonServerModules ++ [
          ./nixos/hosts/homelab-node-01
        ];
      };

      # Déploiement Day-2 déclaratif via Colmena (extensible multi-serveurs)
      colmena = {
        meta = {
          nixpkgs = import nixpkgs { system = serverSystem; };
        };

        defaults = {
          imports = commonServerModules;
          deployment = {
            targetUser = "qsw";
            buildOnTarget = false;
          };
        };

        homelab-node-01 = {
          deployment = {
            targetHost = "192.168.1.50";
            tags = [
              "baremetal"
              "k3s-server"
            ];
          };
          imports = [ ./nixos/hosts/homelab-node-01 ];
        };
      };

      colmenaHive = colmena.lib.makeHive self.colmena;
    };
}
