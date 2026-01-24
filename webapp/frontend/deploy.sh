#!/bin/bash

# Mastermind Game - Docker Build & Deploy Script

set -e

IMAGE_NAME="flaginwind/mastermind64"
IMAGE_TAG="latest"
CONTAINER_NAME="mastermind-game"
PORT="80"

echo "================================"
echo "Mastermind Game Docker Deploy"
echo "================================"

# Color codes
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 1. Build Docker image
echo -e "${BLUE}[1/3] Building Docker image for AMD64 platform...${NC}"
docker build --platform linux/amd64 -t ${IMAGE_NAME}:${IMAGE_TAG} .
echo -e "${GREEN}✓ Image built successfully${NC}"

# 2. Stop and remove existing container (if any)
echo -e "${BLUE}[2/3] Cleaning up existing containers...${NC}"
if docker ps -a --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    echo "Stopping existing container..."
    docker stop ${CONTAINER_NAME} || true
    echo "Removing existing container..."
    docker rm ${CONTAINER_NAME} || true
fi
echo -e "${GREEN}✓ Cleanup complete${NC}"

# 3. Run new container
echo -e "${BLUE}[3/3] Starting new container...${NC}"
docker run -d -p ${PORT}:80 --name ${CONTAINER_NAME} ${IMAGE_NAME}:${IMAGE_TAG}
echo -e "${GREEN}✓ Container started successfully${NC}"

# Show status
echo ""
echo "================================"
echo -e "${GREEN}Deployment Complete!${NC}"
echo "================================"
echo "Container: ${CONTAINER_NAME}"
echo "Image: ${IMAGE_NAME}:${IMAGE_TAG}"
echo "URL: http://localhost:${PORT}"
echo ""
echo "Useful commands:"
echo "  - View logs:     docker logs ${CONTAINER_NAME}"
echo "  - Stop:          docker stop ${CONTAINER_NAME}"
echo "  - Start:         docker start ${CONTAINER_NAME}"
echo "  - Remove:        docker rm ${CONTAINER_NAME}"
echo "  - Shell access:  docker exec -it ${CONTAINER_NAME} sh"
echo ""
