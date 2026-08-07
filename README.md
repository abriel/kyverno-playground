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
1. Create a 7-node kind cluster (1 control plane, 6 workers)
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

### Zone Awareness

This policy makes sure that a set of pods belong to a Deployment and ReplicaSet (if used directly)
is spread evenly across Kubernetes Nodes respecting their availability zones.

For this test scenario we launch 1 node in zone "a" and 5 other nodes in zone "b".

By default, Kubernetes spreads pods across nodes evenly, despite their location.
After applying the policy, Kubernetes respects the zone label of a node for scheduling pods.

**Testing Notes**

Scale current application instance to 6 pods:
```bash
kubectl scale --replicas=6 deployment/myapp1
```

Validate that pods are spread across all nodes:
```bash
$ kubectl get pods -o wide
NAME                     READY   STATUS    RESTARTS   AGE   IP            NODE                 NOMINATED NODE   READINESS GATES
myapp1-664b8f47f-4jdf9   1/1     Running   0          7s    10.244.4.11   mycluster1-worker    <none>           <none>
myapp1-664b8f47f-5vrd6   1/1     Running   0          7s    10.244.6.7    mycluster1-worker4   <none>           <none>
myapp1-664b8f47f-cjmtg   1/1     Running   0          72s   10.244.3.6    mycluster1-worker2   <none>           <none>
myapp1-664b8f47f-f9wh6   1/1     Running   0          7s    10.244.5.5    mycluster1-worker3   <none>           <none>
myapp1-664b8f47f-rqmpt   1/1     Running   0          7s    10.244.1.6    mycluster1-worker5   <none>           <none>
myapp1-664b8f47f-w7fpk   1/1     Running   0          7s    10.244.2.8    mycluster1-worker6   <none>           <none>

```

Install the Kyverno policy:
```bash
kubectl apply -f kyverno-policies/spread-zones.yaml
```

Re-install the application instance:
```bash
helm uninstall myapp1
sleep 5
helm install myapp1 ./charts/myapp/
```

Scale the application instance to 6 pods:
```bash
kubectl scale --replicas=6 deployment/myapp1
```

Validate that pods are spread odd in term of nodes, but half of pods are in zone "a", another half of them are in zone "b"
```bash
$ kubectl get pods -o wide
NAME                      READY   STATUS    RESTARTS   AGE   IP            NODE                 NOMINATED NODE   READINESS GATES
myapp1-7598d658f5-6qmhg   1/1     Running   0          13s   10.244.4.18   mycluster1-worker    <none>           <none>
myapp1-7598d658f5-dl8rz   1/1     Running   0          13s   10.244.4.17   mycluster1-worker    <none>           <none>
myapp1-7598d658f5-g7ktw   1/1     Running   0          40s   10.244.6.9    mycluster1-worker4   <none>           <none>
myapp1-7598d658f5-ghkqk   1/1     Running   0          13s   10.244.2.10   mycluster1-worker6   <none>           <none>
myapp1-7598d658f5-tzqj4   1/1     Running   0          40s   10.244.4.16   mycluster1-worker    <none>           <none>
myapp1-7598d658f5-xr8ds   1/1     Running   0          40s   10.244.3.7    mycluster1-worker2   <none>           <none>

$ kubectl get nodes -L zone
NAME                       STATUS   ROLES           AGE    VERSION   ZONE
mycluster1-control-plane   Ready    control-plane   3h3m   v1.35.5   
mycluster1-worker          Ready    <none>          3h3m   v1.35.5   a
mycluster1-worker2         Ready    <none>          3h3m   v1.35.5   b
mycluster1-worker3         Ready    <none>          3h3m   v1.35.5   b
mycluster1-worker4         Ready    <none>          3h3m   v1.35.5   b
mycluster1-worker5         Ready    <none>          3h3m   v1.35.5   b
mycluster1-worker6         Ready    <none>          3h3m   v1.35.5   b

```

