#!/bin/bash
set -e

# Create cluster
if ! kind get clusters | grep -q mycluster1; then
  kind create cluster --config kind-config.yaml
else
  echo -ne "=== Kubernetes cluster is created already:\n\n"
  kubectl version
  echo
fi

# Install kyverno via Helm
if ! helm list -n kyverno --deployed | grep -q kyverno ;then
  echo "Installing Kyverno..."
  helm repo add kyverno https://kyverno.github.io/kyverno/
  helm repo update
  helm install kyverno kyverno/kyverno -n kyverno --create-namespace --version 3.8.2
else
  echo -ne "=== Kyverno is deployed already:\n\n"
  helm list -n kyverno --deployed
  echo
fi

echo "Waiting for Kyverno to be ready..."
kubectl wait deployment kyverno-admission-controller --for condition=Available --timeout=120s -n kyverno
kubectl wait deployment kyverno-background-controller --for condition=Available --timeout=120s -n kyverno

echo -ne "\n=== Launching KIND Cloud Provider for Load Balancer feature...\n"
if docker compose ps 2>/dev/null >&2 ;then
  CMD="docker compose"
elif docker-compose ps 2>/dev/null >&2 ;then
  CMD="docker-compose"
else
  echo "Please install docker compose"
  exit 1
fi
cd $(dirname $(realpath $0))
$CMD up -d
echo

echo "=== Setup complete! ==="
echo "Nodes: $(kubectl get nodes --no-headers | wc -l)"
echo "Node zones:"
kubectl get nodes -L zone
