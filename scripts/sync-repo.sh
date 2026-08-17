#!/usr/bin/env bash

set -e

GITEA_URL="git.homelab.local"
GITEA_ACCOUNT="gitea_admin"
GITEA_PASSWORD="gitea_admin"
REPO_NAME="home-lab"

# URL complète avec credentials et chemin du repo
FULL_URL="http://${GITEA_ACCOUNT}:${GITEA_PASSWORD}@${GITEA_URL}/${GITEA_ACCOUNT}/${REPO_NAME}.git"

# Vérifie si la remote 'gitea' existe
if ! git remote | grep -q "^gitea$"; then
  echo "Ajout de la remote gitea..."
  git remote add gitea "${FULL_URL}"
else
  echo "La remote gitea existe déjà, mise à jour de l'URL..."
  git remote set-url gitea "${FULL_URL}"
fi

# Push systématique de la branche courante (ou main)
echo "Synchronisation vers gitea..."
git push -u gitea main
