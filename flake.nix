{
  description = "Dev environment for homelab";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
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
        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            # Infrastructure as Code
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
      });
}
