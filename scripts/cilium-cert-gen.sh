#!/usr/bin/env bash
set -eo pipefail

# Configuration
OUTPUT_DIR="init/cilium/certs"
CA_CN="Cilium Cluster Mesh CA"
CA_ALGO="ecdsa"
CA_SIZE=256

echo "=== Generation du CA Cilium Cluster Mesh ==="
mkdir -p "$OUTPUT_DIR"

if [ -f "$OUTPUT_DIR/ca.pem" ] && [ -f "$OUTPUT_DIR/ca-key.pem" ]; then
  echo "CA files already exist in $OUTPUT_DIR. Skipping generation."
else
  cd "$OUTPUT_DIR"

  # Creation du CSR (Certificate Signing Request)
  cat <<EOF >ca-csr.json
{
  "CN": "${CA_CN}",
  "key": {
    "algo": "${CA_ALGO}",
    "size": ${CA_SIZE}
  },
  "names": [
    {
      "O": "Cilium",
      "OU": "Cluster Mesh"
    }
  ]
}
EOF

  # Generation du certificat et de la cle
  echo "Generating CA in $OUTPUT_DIR..."
  cfssl gencert -initca ca-csr.json | cfssljson -bare ca

  # Nettoyage
  rm ca-csr.json ca.csr
  cd - >/dev/null
fi

echo "CA present :"
ls -l "$OUTPUT_DIR/ca.pem" "$OUTPUT_DIR/ca-key.pem"

echo ""
echo "=== Instructions pour l'installation ==="
echo ""
echo "# Cluster $1"
pwd
kubectl create secret generic cilium-ca \
  --from-file=ca.crt="$OUTPUT_DIR"/ca.pem \
  --from-file=ca.key="$OUTPUT_DIR"/ca-key.pem \
  -n kube-system --context "${1}" --dry-run=client -o yaml | kubectl apply --context "${1}" -f - &&
  kubectl label secret cilium-ca -n kube-system --context "${1}" app.kubernetes.io/managed-by=Helm --overwrite &&
  kubectl annotate secret cilium-ca -n kube-system --context "${1}" meta.helm.sh/release-name=kube-system-cilium --overwrite &&
  kubectl annotate secret cilium-ca -n kube-system --context "${1}" meta.helm.sh/release-namespace=kube-system --overwrite
