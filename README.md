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

## Kyverno Policies

### Mutate Replicas

This policy makes sure that number of pods in a Deployment or ReplicaSet (if used directly) is at least 3.
However, we leave an ability to scale in (reduce) the amount of pods later with the `kubectl scale` command (as intentional operation).

**Testing Notes**

Deploy our simple application:
```bash
helm install myapp1 ./charts/myapp
```

Validate there is only one pod running:
```bash
$ kubectl get pods
NAME                      READY   STATUS    RESTARTS   AGE
myapp1-664b8f47f-k97fw    1/1     Running   0          16h

```

Install the Kyverno policy:
```bash
kubectl apply -f kyverno-policies/mutate-replicas.yaml
```

Deploy another instance of our application:
```bash
helm install myapp3 ./charts/myapp
```

Validate there are 3 pods running:
```bash
$ kubectl get pods
NAME                      READY   STATUS    RESTARTS   AGE
myapp1-664b8f47f-k97fw    1/1     Running   0          16h
myapp3-6f5f7c477c-7nxbh   1/1     Running   0          19m
myapp3-6f5f7c477c-9clld   1/1     Running   0          19m
myapp3-6f5f7c477c-gxdfd   1/1     Running   0          19m

```

