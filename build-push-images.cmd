@echo off
setlocal
cd /d "%~dp0"

echo === Building PadelMate images for Kubernetes ===
docker build -t knavel/padelmate:gateway-k8s-v1 -f gateway/Dockerfile . || goto :error
docker build -t knavel/padelmate:auth-k8s-v1 -f services/auth-service/Dockerfile services/auth-service || goto :error
docker build -t knavel/padelmate:court-k8s-v1 -f services/court-service/Dockerfile services/court-service || goto :error
docker build -t knavel/padelmate:booking-k8s-v1 -f services/booking-service/Dockerfile services/booking-service || goto :error
docker build -t knavel/padelmate:match-k8s-v1 -f services/match-service/Dockerfile services/match-service || goto :error

echo.
echo === Pushing images to Docker Hub ===
docker push knavel/padelmate:gateway-k8s-v1 || goto :error
docker push knavel/padelmate:auth-k8s-v1 || goto :error
docker push knavel/padelmate:court-k8s-v1 || goto :error
docker push knavel/padelmate:booking-k8s-v1 || goto :error
docker push knavel/padelmate:match-k8s-v1 || goto :error

echo.
echo All images were built and pushed successfully.
goto :eof

:error
echo.
echo ERROR: A build or push command failed. Check the message above.
exit /b 1
