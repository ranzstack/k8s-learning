#!/bin/bash

# =============================================================================
# bootstrap.sh — Local Kubernetes Learning Environment Setup
# =============================================================================
# This script sets up your entire local Kubernetes environment from scratch.
# Run this whenever you need to recreate your kind cluster.
#
# What it does:
#   1. Creates a kind cluster with port mappings (so ingress works)
#   2. Installs ArgoCD (the GitOps deployment tool)
#   3. Installs the nginx ingress controller (routes external traffic into cluster)
#   4. Applies the ArgoCD ingress rule (so argocd.local works)
#   5. Prints the ArgoCD admin password
#
# Prerequisites:
#   - Docker Desktop must be running
#   - kind and kubectl must be installed (brew install kind kubectl)
#
# Usage:
#   chmod +x bootstrap.sh   # make it executable (only needed once)
#   ./bootstrap.sh          # run it
# =============================================================================

set -e  # stop the script immediately if any command fails

echo ""
echo "================================================"
echo " Kubernetes Learning Environment Bootstrap"
echo "================================================"
echo ""

# =============================================================================
# PRE-CHECK: Make sure Docker Desktop is running
# =============================================================================
# kind runs Kubernetes inside Docker containers. If Docker is not running,
# nothing will work. This check catches that early with a clear error message.
# =============================================================================

echo ">>> PRE-CHECK: Verifying Docker is running..."
if ! docker info > /dev/null 2>&1; then
  echo ""
  echo "  ERROR: Docker is not running."
  echo "  Please open Docker Desktop and wait for it to fully start, then run this script again."
  echo ""
  exit 1
fi
echo "    Docker is running."
echo ""

# =============================================================================
# STEP 1: Create the kind cluster
# =============================================================================
# kind runs Kubernetes inside a Docker container on your Mac.
# The config file sets up:
#   - Port mappings: Mac port 80/443 → kind node port 80/443 (needed for ingress)
#   - Node label: ingress-ready=true (needed for nginx ingress controller to schedule)
# =============================================================================

echo ">>> STEP 1: Creating kind cluster..."
echo "    (This runs Kubernetes inside a Docker container on your Mac)"
echo ""

# Check if the cluster already exists and delete it if so
if kind get clusters | grep -q "learning"; then
  echo "    Found existing 'learning' cluster — deleting it first..."
  kind delete cluster --name learning
fi

kind create cluster --name learning --config "$(dirname "$0")/kind-cluster-config.yaml"

echo ""
echo "    Cluster created. kubectl is now pointing at kind-learning."
echo ""

# =============================================================================
# STEP 2: Install ArgoCD
# =============================================================================
# ArgoCD is a GitOps tool — it watches your GitHub repo and automatically
# deploys changes to the cluster. It runs as a set of pods in the 'argocd' namespace.
#
# We apply the official ArgoCD install manifest from GitHub.
# The error about CRD annotation being too long is a known harmless issue — ignore it.
#
# In EKS, teams install ArgoCD once during cluster setup using Helm.
# =============================================================================

echo ">>> STEP 2: Installing ArgoCD..."
echo "    (ArgoCD watches your GitHub repo and auto-deploys changes)"
echo ""

kubectl create namespace argocd

# Apply the official ArgoCD install manifest (pulls from GitHub)
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml 2>&1 \
  | grep -v "The CustomResourceDefinition" || true  # suppress the known harmless CRD warning

echo ""
echo "    Waiting for ArgoCD pods to be ready (this may take a minute)..."
kubectl wait --for=condition=Ready pods --all -n argocd --timeout=180s

echo ""
echo "    ArgoCD is running."
echo ""

# =============================================================================
# STEP 3: Install the nginx ingress controller
# =============================================================================
# The ingress controller is the software that sits at the edge of the cluster
# and routes external traffic to the right Service based on Ingress rules.
#
# We use the nginx ingress controller locally.
# In EKS, teams use the AWS Load Balancer Controller instead (same concept).
#
# This is cluster infrastructure — installed once, not managed by ArgoCD.
# =============================================================================

echo ">>> STEP 3: Installing nginx ingress controller..."
echo "    (This routes external traffic from your Mac into the cluster)"
echo ""

# Apply the nginx ingress controller manifest (kind-specific version)
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.12.2/deploy/static/provider/kind/deploy.yaml 2>&1 | tail -3

echo ""
echo "    Waiting for ingress controller to be ready..."
kubectl wait --namespace ingress-nginx \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=120s

echo ""
echo "    Ingress controller is running."
echo ""

# =============================================================================
# STEP 4: Apply the ArgoCD ingress rule
# =============================================================================
# This tells the ingress controller to route traffic from argocd.local
# to the ArgoCD server service inside the cluster.
#
# This is applied directly (not via ArgoCD) because ArgoCD needs to be
# accessible before it can manage its own ingress rule — chicken and egg problem.
#
# Make sure argocd.local is in your /etc/hosts:
#   127.0.0.1 argocd.local
# =============================================================================

echo ">>> STEP 4: Applying ArgoCD ingress rule..."
echo "    (So you can access ArgoCD at http://argocd.local)"
echo ""

kubectl apply -f "$(dirname "$0")/k8s-apps/argocd/ingress.yaml"

echo ""
echo "    ArgoCD ingress rule applied."
echo ""

# =============================================================================
# STEP 5: Print the ArgoCD admin password
# =============================================================================
# ArgoCD generates a random admin password on first install and stores it
# as a Kubernetes Secret. We decode it here for you.
#
# Username is always: admin
# =============================================================================

echo ">>> STEP 5: Retrieving ArgoCD admin password..."
echo ""

ARGOCD_PASSWORD=$(kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d)

echo "================================================"
echo " Setup Complete!"
echo "================================================"
echo ""
echo " ArgoCD UI:  http://argocd.local"
echo " Username:   admin"
echo " Password:   $ARGOCD_PASSWORD"
echo ""
echo " Next steps:"
echo "   1. Open http://argocd.local in your browser"
echo "   2. Login with the credentials above"
echo "   3. Create a new ArgoCD app pointing at your GitHub repo:"
echo "      - Repo:      https://github.com/ranzstack/k8s-apps"
echo "      - Path:      my-webapp"
echo "      - Namespace: default"
echo "   4. Open http://my-webapp.local to see your app"
echo ""
echo " Make sure these are in your /etc/hosts (run once if not already there):"
echo "   sudo sh -c 'echo \"127.0.0.1 my-webapp.local\" >> /etc/hosts'"
echo "   sudo sh -c 'echo \"127.0.0.1 argocd.local\" >> /etc/hosts'"
echo ""
