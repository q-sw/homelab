#!/bin/sh
set -e

POD_NAME="$(hostname)"
echo "Starting autounseal sidecar on $POD_NAME..."

echo "Waiting for Vault local API on 127.0.0.1:8200..."
until nc -z 127.0.0.1 8200 2>/dev/null; do
  sleep 2
done

# Seul vault-0 gère l'initialisation du cluster Raft
if [ "$POD_NAME" = "vault-0" ]; then
  STATUS=$(curl -s http://127.0.0.1:8200/v1/sys/health || true)
  INITIALIZED=$(echo "$STATUS" | jq -r '.initialized // false')

  if [ "$INITIALIZED" = "false" ]; then
    echo "Initializing primary Raft cluster on vault-0..."
    INIT_RESP=$(curl -s -X POST http://127.0.0.1:8200/v1/sys/init -d '{"secret_shares":3, "secret_threshold":2}')
    KEY1=$(echo "$INIT_RESP" | jq -r '.keys_base64[0]')
    KEY2=$(echo "$INIT_RESP" | jq -r '.keys_base64[1]')
    KEY3=$(echo "$INIT_RESP" | jq -r '.keys_base64[2]')
    ROOT_TOKEN=$(echo "$INIT_RESP" | jq -r '.root_token')

    echo "Saving unseal keys to Kubernetes Secret 'vault-unseal-keys'..."
    kubectl create secret generic vault-unseal-keys \
      --from-literal=key1="$KEY1" \
      --from-literal=key2="$KEY2" \
      --from-literal=key3="$KEY3" \
      --from-literal=root_token="$ROOT_TOKEN" \
      --dry-run=client -o yaml | kubectl apply -f -
  fi
else
  echo "Secondary node $POD_NAME: waiting for vault-0 to complete initialization..."
  until kubectl get secret vault-unseal-keys >/dev/null 2>&1; do
    sleep 3
  done
  echo "vault-unseal-keys Secret detected."
fi

# Boucle continue d'unseal pour tous les pods (vault-0, vault-1, vault-2)
echo "Starting continuous unseal monitoring loop on $POD_NAME..."
while true; do
  STATUS=$(curl -s http://127.0.0.1:8200/v1/sys/health || true)
  SEALED=$(echo "$STATUS" | jq -r '.sealed // true')

  if [ "$SEALED" = "true" ]; then
    echo "Unsealing $POD_NAME..."
    if KEY1=$(kubectl get secret vault-unseal-keys -o jsonpath='{.data.key1}' 2>/dev/null | base64 -d) && \
       KEY2=$(kubectl get secret vault-unseal-keys -o jsonpath='{.data.key2}' 2>/dev/null | base64 -d); then
      curl -s -X POST http://127.0.0.1:8200/v1/sys/unseal -d "{\"key\":\"$KEY1\"}" > /dev/null
      curl -s -X POST http://127.0.0.1:8200/v1/sys/unseal -d "{\"key\":\"$KEY2\"}" > /dev/null
      echo "$POD_NAME unsealed successfully!"
    fi
  fi
  sleep 15
done
