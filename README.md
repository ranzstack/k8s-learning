# Learning Kubernetes with kind

A hands-on guide to Kubernetes fundamentals using a local cluster.
Built to understand what your team's EKS setup is actually doing.

---

## Prerequisites

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) — must be installed and running

## Installation

Install the two CLI tools you need:

```bash
brew install kind kubectl
```

- **kind** — runs a Kubernetes cluster inside Docker containers on your laptop
- **kubectl** — the command-line tool for talking to any Kubernetes cluster (local or EKS)

## Create the cluster

```bash
kind create cluster --name learning
```

This spins up a Docker container that acts as a Kubernetes node, installs the control plane inside it, and configures `kubectl` to point at it automatically.

Takes about 30–60 seconds. When done, you'll see:

```
Set kubectl context to "kind-learning"
```

## Verify it's running

```bash
kubectl get nodes
```

Expected output:

```
NAME                     STATUS   ROLES           AGE   VERSION
learning-control-plane   Ready    control-plane   1m    v1.36.1
```

`Ready` means the cluster is healthy and accepting workloads.

## Daily workflow

Docker Desktop must be running before you use the cluster.

| Task | Command |
|------|---------|
| Check cluster is up | `kubectl get nodes` |
| See everything running | `kubectl get all` |
| Switch to this cluster | `kubectl config use-context kind-learning` |
| Stop the cluster | `kind delete cluster --name learning` |
| Recreate the cluster | `kind create cluster --name learning` |

## How kubectl knows where to point

When kind created the cluster, it wrote connection details into `~/.kube/config`. This file is how `kubectl` knows which cluster to talk to, and how to authenticate. You can inspect it with:

```bash
kubectl config view
```

In EKS, your team's CI/CD or `aws eks update-kubeconfig` populates this same file for the production cluster.

## Lessons

| Folder | Topic |
|--------|-------|
| `01-pods/` | Pods — the smallest deployable unit |
| `02-deployments/` | Deployments — managing multiple pod replicas |
| `03-services/` | Services — networking between pods |
| `04-namespaces/` | Namespaces — isolating environments within a cluster |
| `05-configmaps-secrets/` | ConfigMaps & Secrets — injecting config into pods |
| `06-ingress/` | Ingress — routing external traffic into the cluster |
