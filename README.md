# Local Kubernetes Environment for Kyverno Testing

## Setup Instructions

### Prerequisites
- Docker (version 20.10+ recommended)
- Docker compose plugin or docker-compose cli tool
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

### Node Zones

The cluster is configured with labeled worker nodes:
- Worker node 1: `zone=a`
- Worker node 2: `zone=b`

Verify zones:
```bash
kubectl get nodes -L zone
```

## Tear down / Clean up

Just run the teardown script:
```bash
./teardown.sh
```

# Kyverno Policies

### Mutate Replicas

This policy makes sure that number of pods in a Deployment or ReplicaSet (if used directly) is at least 3.
However, we leave an ability to scale in (reduce) amount of pods later with the `kubectl scale` command (as intentional operation).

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

# Notes

### Trust
It seems we trust our Dev team so much so we allow them to deploy on Production clusters on their own whatever they want.
Zone awarness and high availability usually is OFF on Dev clusters to save costs.
If the Task is about to enforce high availability, I assume we are speaking about Production clusters.

### Validating vs. Mutating policy
If our goal is to enforce HA and don't disturb developers ("they don’t want to deal with AWS related stuff" (c)), 
we choose Mutation policy type.
Therefore we are going to inject necessary for HA attributes into Deployment / ReplicaSet specs, such as `replicas`.
Worth to mention, this method might not be good with ArgoCD-like tools as a drift in manifests will be detected constantly.

### Software delivery pipeline
 As best practice for Production environment I may suggest the following design concepts:
- developers don't have access to Kube clusters
- we have one common Helm chart which is suitable for our applications. Necessary features can be enabled via Values:
whether we want an external endpoint, or a cache layer as dependency, or etc...
- Helm chart would have production-ready configuration such as replica count and zone anti-affinity, 
explicitly, without monkey patching on Kyverno level.
- With common Helm chart would be easier to manage HPA configurations.
- Software delivery must include QA phase: Dev -> QA -> Test (Stage) -> Prod.
- `image` and `tag` change during a release to be done with an approval from QA team.
- ArgoCD-like tools should be used to simplify observability and rollback in an emergency case (e.g. missed bug).

### Note about scale subresource
During apply the kyverno-policies/mutate-replicas.yaml policy, we notice the warning:
```
Warning: You are matching on replicas but not including the scale subresource in the policy.
```

If developer would like to reduce the number of replicas (e.g. kubectl scale --replicas=2 deployment/myapp4)
he would do that intentionally and that is not the default "don't want to deal" behavior.
In this case we should respect the developer assuming he has a reason.
Thus, not including the scale subresource in the policy is by design.

### About StatefulSets
StatefulSets are common for stateful workloads such as databases and message queues;
therefore they have different scheduling semantics - we often want pods on specific nodes (e.g. due to persistent volume locality).
We could add an exclusion block, for example
```
  exclude:
    any:
    - resources:
        kinds:
        - StatefulSet
```
but since we use "match.any.resources.kinds", using "exclude" is technical rudiment.

We cannot blindly increase number of pods for database or MQ workloads - 
that should be well controlled, therefore we don't do monkey patching for StatefulSets.

### Hotspots
Our test scenario with 1 node in zone "a" and 5 in zone "b" creates hotspot on individual node (overload):
scheduling 6 pods, the policy makes them spread: 3 pods in zone "a" on only 1 node (!) and 3 pods in zone "b" on remaining nodes.
In real world, it is Platform team responsibility to have good number of nodes in each availability zone,
and we can assume there will be quite good node distibution.

If we add additional "topologyKey: kubernetes.io/hostname" to the policy
(which is good for real Production environment, but not for our show case),
with the uneven node configuration (1-5) we are limited with 3 pods.
4th pod fail to be scheduled: 
```
0/7 nodes are available: 1 node(s) had untolerated taint(s), 6 node(s) 
didn't match pod topology spread constraints. no new claims to deallocate, preemption: 0/7 nodes are available: 
1 Preemption is not helpful for scheduling, 6 No preemption victims found for incoming pod.
```

### Kyverno blast radius
System namespaces are excluded from Kyverno AdmissionReview process (by default, not so secure for real Production).
See: 
```bash
kubectl get configmap -n kyverno kyverno -o yaml
```
But that gives us ability do not worry about system namespaces on the policy level.

### KIND cloud provider
The `cloud-provider-kind` (https://github.com/kubernetes-sigs/cloud-provider-kind)
that we run to have features like Load Balancer which is required for Ingress - 
it is actually not needed for our test scenarios.

I decided to leave it just in case if this solution would be found useful as PoC for local development.
