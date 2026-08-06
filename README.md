# Local Kubernetes Environment for Kyverno Testing

## Setup Instructions

### Prerequisites
- Docker (version 20.10+ recommended)
- asdf (0.18+) (https://asdf-vm.com/)

Expecting to have `$HOME/.asdf/shims` in your $PATH environment variable.

### Installation Script

Run the provided script to install required tools:

```bash
./setup-asdf-plugins.sh

asdf install
```

Run the provided setup script to create a multi-node cluster with Kyverno:

```bash
./setup-mycluster1.sh
```

This will:
1. Create a 3-node kind cluster (1 control plane, 2 workers)
2. Install Kyverno with default configuration
3. Install Load Balancer for Ingress

## Node Zones

The cluster is configured with labeled worker nodes:
- Worker node 1: `zone=a`
- Worker node 2: `zone=b`

Verify zones:
```bash
kubectl get nodes -L zone
```
