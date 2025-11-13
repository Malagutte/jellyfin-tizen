#!/bin/bash

# Helper script for building Jellyfin Tizen app using Docker
# Usage: ./build-docker.sh [command]

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
IMAGE_NAME="jellyfin-tizen:latest"
CONTAINER_NAME="jellyfin-tizen-builder"

# Functions
print_usage() {
    echo "Jellyfin Tizen Docker Build Helper"
    echo ""
    echo "Usage: $0 [command]"
    echo ""
    echo "Commands:"
    echo "  build-image     Build the Docker image"
    echo "  shell           Start an interactive shell in the container"
    echo "  build-wgt       Build the WGT package (requires jellyfin-web)"
    echo "  connect-tv      Connect to Samsung TV via SDB"
    echo "  install-tv      Install WGT to Samsung TV"
    echo "  devices         List connected devices"
    echo "  help            Show this help message"
    echo ""
    echo "Environment Variables:"
    echo "  JELLYFIN_WEB_DIR  Path to jellyfin-web/dist directory"
    echo "  TV_IP             Samsung TV IP address"
    echo "  DEVICE_NAME       Device name from 'sdb devices'"
}

build_image() {
    echo -e "${GREEN}Building Docker image...${NC}"
    docker build -t "$IMAGE_NAME" .
    echo -e "${GREEN}Docker image built successfully!${NC}"
}

start_shell() {
    echo -e "${GREEN}Starting interactive shell...${NC}"
    docker run -it --rm \
        -v "$(pwd):/app" \
        -v tizen-data:/root/tizen-studio-data \
        --network host \
        "$IMAGE_NAME" \
        /bin/bash
}

build_wgt() {
    if [ -z "$JELLYFIN_WEB_DIR" ]; then
        echo -e "${RED}Error: JELLYFIN_WEB_DIR environment variable not set${NC}"
        echo "Please set it to the path of jellyfin-web/dist directory"
        echo "Example: export JELLYFIN_WEB_DIR=/path/to/jellyfin-web/dist"
        exit 1
    fi

    if [ ! -d "$JELLYFIN_WEB_DIR" ]; then
        echo -e "${RED}Error: Directory $JELLYFIN_WEB_DIR does not exist${NC}"
        exit 1
    fi

    echo -e "${GREEN}Building WGT package...${NC}"
    docker run -it --rm \
        -v "$(pwd):/app" \
        -v "$JELLYFIN_WEB_DIR:/jellyfin-web" \
        -v tizen-data:/root/tizen-studio-data \
        --network host \
        "$IMAGE_NAME" \
        /bin/bash -c "JELLYFIN_WEB_DIR=/jellyfin-web npm ci --no-audit && \
                      tizen build-web -e '.*' -e gulpfile.babel.js -e README.md -e 'node_modules/*' -e 'package*.json' -e 'yarn.lock' && \
                      tizen package -t wgt -o . -- .buildResult"
    
    if [ -f "Jellyfin.wgt" ]; then
        echo -e "${GREEN}WGT package built successfully: Jellyfin.wgt${NC}"
    else
        echo -e "${RED}Error: WGT package was not created${NC}"
        exit 1
    fi
}

connect_tv() {
    if [ -z "$TV_IP" ]; then
        echo -e "${YELLOW}Please enter your Samsung TV IP address:${NC}"
        read -r TV_IP
    fi

    echo -e "${GREEN}Connecting to TV at $TV_IP...${NC}"
    docker run -it --rm \
        -v "$(pwd):/app" \
        -v tizen-data:/root/tizen-studio-data \
        --network host \
        "$IMAGE_NAME" \
        sdb connect "$TV_IP"
}

install_tv() {
    if [ ! -f "Jellyfin.wgt" ]; then
        echo -e "${RED}Error: Jellyfin.wgt not found${NC}"
        echo "Please build the WGT package first using: $0 build-wgt"
        exit 1
    fi

    if [ -z "$DEVICE_NAME" ]; then
        echo -e "${YELLOW}Listing available devices...${NC}"
        docker run -it --rm \
            -v "$(pwd):/app" \
            -v tizen-data:/root/tizen-studio-data \
            --network host \
            "$IMAGE_NAME" \
            sdb devices
        
        echo -e "${YELLOW}Please enter the device name:${NC}"
        read -r DEVICE_NAME
    fi

    echo -e "${GREEN}Installing Jellyfin.wgt to $DEVICE_NAME...${NC}"
    docker run -it --rm \
        -v "$(pwd):/app" \
        -v tizen-data:/root/tizen-studio-data \
        --network host \
        "$IMAGE_NAME" \
        tizen install -n Jellyfin.wgt -t "$DEVICE_NAME"
    
    echo -e "${GREEN}Installation complete!${NC}"
}

list_devices() {
    echo -e "${GREEN}Listing connected devices...${NC}"
    docker run -it --rm \
        -v "$(pwd):/app" \
        -v tizen-data:/root/tizen-studio-data \
        --network host \
        "$IMAGE_NAME" \
        sdb devices
}

# Main script
case "${1:-help}" in
    build-image)
        build_image
        ;;
    shell)
        start_shell
        ;;
    build-wgt)
        build_wgt
        ;;
    connect-tv)
        connect_tv
        ;;
    install-tv)
        install_tv
        ;;
    devices)
        list_devices
        ;;
    help|*)
        print_usage
        ;;
esac
