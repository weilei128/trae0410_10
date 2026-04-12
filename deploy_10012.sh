#!/bin/bash

PORT=10012
IMAGE_NAME="blog_${PORT}"
CONTAINER_NAME="blog_${PORT}"
DATA_DIR="/opt/blog_${PORT}/data"
LOG_DIR="/opt/blog_${PORT}/logs"

echo "=== Stopping and removing old container ==="
docker stop ${CONTAINER_NAME} 2>/dev/null || true
docker rm ${CONTAINER_NAME} 2>/dev/null || true

echo "=== Removing old image ==="
docker rmi ${IMAGE_NAME} 2>/dev/null || true

echo "=== Creating directories ==="
mkdir -p ${DATA_DIR}
mkdir -p ${LOG_DIR}

echo "=== Building Docker image ==="
docker build -t ${IMAGE_NAME} .

echo "=== Running container ==="
docker run -d \
    --name ${CONTAINER_NAME} \
    -p ${PORT}:${PORT} \
    -v ${DATA_DIR}:/app/data \
    -v ${LOG_DIR}:/var/log/blog_${PORT} \
    --restart unless-stopped \
    ${IMAGE_NAME}

echo "=== Waiting for service to start ==="
sleep 10

echo "=== Checking container status ==="
docker ps -a | grep ${CONTAINER_NAME}

echo "=== Deployment completed ==="
echo "Container: ${CONTAINER_NAME}"
echo "Port: ${PORT}"
echo "Data directory: ${DATA_DIR}"
echo "Log directory: ${LOG_DIR}"
