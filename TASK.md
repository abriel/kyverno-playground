# The Story

You as a member of a platform team are responsible for providing working kubernetes cluster with minimum effort for developers to deploy their applications. Developers write their own applications manifests (like Deployment, Services, Ingresses), but they don’t want to deal with AWS related stuff like zones and high availability. Luckily you as a kubernetes administrator can enforce some of those rules inside the kubernetes cluster on your own.

# Tasks

## Local Kubernetes

Create a local Kubernetes cluster suitable for testing your solution.

## Policies

Implement kubernetes policies that will make sure pods for each application are balanced as much as possible across all available zones. If possible, consider some edge cases, like pre-existing configuration of scheduling decisions that some applications might already have, or why the the logic might not work correctly for StatefulSets.
