@echo off
setlocal
cd /d "%~dp0"

echo === Select Docker Desktop Kubernetes context ===
kubectl config use-context docker-desktop || goto :error

echo.
echo === Create namespace ===
kubectl apply -f k8s\00-namespace.yaml || goto :error

echo.
echo === Create or update Kubernetes Secret ===
kubectl create secret generic padelmate-secret -n padelmate --from-literal=AUTH_SECRET=padelmate-dev-secret-2026 --from-literal=DB_USER=padeluser --from-literal=DB_PASSWORD=padelpassword --from-literal=MYSQL_ROOT_PASSWORD=rootpassword --dry-run=client -o yaml | kubectl apply -f -
if errorlevel 1 goto :error

echo.
echo === Create or update MySQL initialization ConfigMap ===
kubectl create configmap mysql-init -n padelmate --from-file=init.sql=database_init.sql --dry-run=client -o yaml | kubectl apply -f -
if errorlevel 1 goto :error

echo.
echo === Apply application configuration ===
kubectl apply -f k8s\01-app-config.yaml || goto :error

echo.
echo === Deploy MySQL with persistent storage ===
kubectl apply -f k8s\02-mysql.yaml || goto :error

echo.
echo === Deploy PadelMate gateway and microservices ===
kubectl apply -f k8s\03-apps.yaml || goto :error

echo.
echo === Deployment submitted. Check Pod readiness with: ===
kubectl get pods -n padelmate
kubectl get services -n padelmate
goto :eof

:error
echo.
echo ERROR: Deployment stopped. Review the failed command above before retrying.
exit /b 1
