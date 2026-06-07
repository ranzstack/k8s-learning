#!/bin/bash

# =============================================================================
# teardown.sh — Tear Down Local Kubernetes Learning Environment
# =============================================================================
# This script cleanly removes everything we set up for local Kubernetes learning.
#
# What it does:
#   1. Deletes the kind cluster (removes all pods, namespaces, everything inside)
#   2. Removes my-webapp.local and argocd.local from /etc/hosts
#
# Note: Docker Desktop itself is NOT uninstalled — just the cluster inside it.
# Note: kind and kubectl are NOT uninstalled — just the cluster they were pointing at.
#
# Usage:
#   chmod +x teardown.sh   # make it executable (only needed once)
#   ./teardown.sh          # run it
# =============================================================================

set -e  # stop the script immediately if any command fails

echo ""
echo "================================================"
echo " Kubernetes Learning Environment Teardown"
echo "================================================"
echo ""

# =============================================================================
# STEP 1: Delete the kind cluster
# =============================================================================
# This removes the Docker container that was acting as the Kubernetes node.
# Everything inside the cluster (pods, namespaces, ArgoCD, your app) is deleted.
# Your YAML files in Git are untouched — you can recreate everything with bootstrap.sh.
# =============================================================================

echo ">>> STEP 1: Deleting kind cluster..."
echo "    (Removes the Docker container running Kubernetes)"
echo ""

if kind get clusters | grep -q "learning"; then
  kind delete cluster --name learning
  echo "    Cluster 'learning' deleted."
else
  echo "    No 'learning' cluster found — skipping."
fi

echo ""

# =============================================================================
# STEP 2: Remove /etc/hosts entries
# =============================================================================
# We added two fake domain entries to your Mac's /etc/hosts file:
#   127.0.0.1 my-webapp.local
#   127.0.0.1 argocd.local
#
# This step removes them cleanly.
# Requires sudo because /etc/hosts is a system file.
# =============================================================================

echo ">>> STEP 2: Removing /etc/hosts entries..."
echo "    (Removing my-webapp.local and argocd.local from your Mac)"
echo ""

# Remove the entries using sed — needs sudo for system file access
sudo sed -i '' '/my-webapp\.local/d' /etc/hosts
sudo sed -i '' '/argocd\.local/d' /etc/hosts

echo "    Removed my-webapp.local and argocd.local from /etc/hosts."
echo ""

# =============================================================================
# Done
# =============================================================================

echo "================================================"
echo " Teardown Complete!"
echo "================================================"
echo ""
echo " What was removed:"
echo "   - kind cluster 'learning' (all pods, namespaces, ArgoCD, your app)"
echo "   - my-webapp.local from /etc/hosts"
echo "   - argocd.local from /etc/hosts"
echo ""
echo " What was NOT removed:"
echo "   - Docker Desktop"
echo "   - kind and kubectl (CLI tools)"
echo "   - Your YAML files in Git (safe in GitHub)"
echo ""
echo " To recreate everything, run: ./bootstrap.sh"
echo ""
