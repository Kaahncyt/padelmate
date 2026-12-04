# PadelMateV2 - Deployment with Kubernetes on Docker Desktop

This folder adds Kubernetes manifests for the existing PadelMateV2 Compose project.
It deploys the gateway and four Node.js microservices as Deployments (2 replicas each),
and MySQL as a single-replica StatefulSet with persistent storage.

## Requirements

- Docker Desktop running with Kubernetes enabled.
- `kubectl` available in CMD.
- Docker Hub access to `knavel/padelmate` (the repository must allow the cluster to pull these tags; if private, configure an imagePullSecret).
- Run `docker login` once before building/pushing images.

## Before starting

1. Keep the existing Compose data. Do not run `docker compose down -v`.
2. If the current Compose MySQL contains data you need, back it up before switching. The Kubernetes MySQL PVC starts as a separate, empty database and initializes from `database_init.sql` only on its first startup.
3. The Secret values in `deploy-k8s.cmd` intentionally match the current development values in `docker-compose.yml`. Replace them with your own strong values before using this outside a local demo. Kubernetes Secret values are not automatically encrypted just because they are stored as Secrets.

## Step 1 - Check Kubernetes

Open CMD in this project folder:

```cmd
kubectl config use-context docker-desktop
kubectl cluster-info
kubectl get nodes
```

The node should show `Ready`.

## Step 2 - Build and push application images

Login to Docker Hub and run:

```cmd
docker login
build-push-images.cmd
```

This creates and pushes these tags:

- `knavel/padelmate:gateway-k8s-v1`
- `knavel/padelmate:auth-k8s-v1`
- `knavel/padelmate:court-k8s-v1`
- `knavel/padelmate:booking-k8s-v1`
- `knavel/padelmate:match-k8s-v1`

The gateway Dockerfile now packages the `frontend` directory into `/frontend`, so the Kubernetes pod does not depend on a local Docker Compose bind mount.

## Step 3 - Deploy

Run:

```cmd
deploy-k8s.cmd
```

The script creates the `padelmate` namespace, a Kubernetes Secret, the MySQL initialization ConfigMap, then applies the StatefulSet, PVC, Services, and Deployments.

## Step 4 - Wait and verify

```cmd
kubectl get pods -n padelmate -w
```

Wait until all application Pods show `Running` and `READY 1/1`, and the MySQL pod is ready. Press `Ctrl+C` to stop watching.

Then run:

```cmd
kubectl get deployments -n padelmate
kubectl get services -n padelmate
kubectl get pvc -n padelmate
kubectl get pods -n padelmate -o wide
```

Each of the five application Deployments should show 2/2 available replicas. MySQL should be 1/1, with its PVC bound.

If any pod is not ready:

```cmd
kubectl describe pod POD_NAME -n padelmate
kubectl logs POD_NAME -n padelmate
```

## Step 5 - Open PadelMate

If Docker Compose is still using host port 3000, stop the Compose app without deleting its volume:

```cmd
docker compose stop
```

Then run this command and keep the terminal open:

```cmd
kubectl port-forward -n padelmate service/gateway 3000:3000
```

Open `http://localhost:3000` in the browser. The port-forward command must remain running while you use the site.

## Step 6 - Demonstrate replication and self-healing

List the gateway Pods:

```cmd
kubectl get pods -n padelmate -l app=gateway
```

Delete one gateway Pod (use its actual name):

```cmd
kubectl delete pod POD_NAME -n padelmate
```

Then watch the replacement:

```cmd
kubectl get pods -n padelmate -l app=gateway -w
```

The Deployment controller should create a replacement to return to 2 replicas. This demonstrates Pod replacement, not protection against the laptop or the entire Kubernetes node shutting down.

## Step 7 - Demonstrate a rolling update

Build and push a new gateway tag after changing the code, for example `gateway-k8s-v2`:

```cmd
docker build -t knavel/padelmate:gateway-k8s-v2 -f gateway/Dockerfile .
docker push knavel/padelmate:gateway-k8s-v2
kubectl set image deployment/gateway gateway=knavel/padelmate:gateway-k8s-v2 -n padelmate
kubectl rollout status deployment/gateway -n padelmate
kubectl rollout history deployment/gateway -n padelmate
```

Update the image tag in `k8s/03-apps.yaml` as well, otherwise a later `kubectl apply` will restore the old tag.

## Useful commands

```cmd
kubectl get all -n padelmate
kubectl get events -n padelmate --sort-by=.metadata.creationTimestamp
kubectl logs deployment/gateway -n padelmate
kubectl rollout status deployment/auth-service -n padelmate
```

## Important architecture notes

- Gateway, Auth, Court, Booking, and Match each start with 2 replicas. Kubernetes Services distribute traffic among ready Pods.
- MySQL remains 1 replica because the current application uses one shared MySQL database. Do not scale this StatefulSet to multiple replicas without designing database replication and consistency first.
- The MySQL StatefulSet owns a PersistentVolumeClaim. Deleting/recreating the MySQL Pod does not normally delete the claim or its data. Do not delete the PVC if you need the database contents.
- `/api/health` in each backend checks its database connection; it is used as the readiness probe. A TCP liveness probe is used for the backend so a temporary database outage does not cause needless backend restarts.
- Docker Desktop Kubernetes on one local node is suitable for demonstrating Kubernetes resources and Pod recovery. It does not provide true 24/7 availability if Docker Desktop, Windows, or the computer is turned off.
