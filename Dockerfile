# Dockerfile for building Jellyfin Tizen app for Samsung Smart TVs
# This image includes all necessary tools to build and deploy to Samsung TVs

FROM node:20-bullseye

# Enable i386 architecture for 32-bit libraries
RUN dpkg --add-architecture i386

# Install system dependencies
RUN apt-get update && apt-get install -y \
    wget \
    curl \
    git \
    unzip \
    zip \
    default-jre \
    rpm2cpio \
    cpio \
    libncurses5 \
    expect \
    libc6:i386 \
    libncurses5:i386 \
    libstdc++6:i386 \
    lib32z1 \
    libbz2-1.0:i386 \
    lib32gcc-s1 \
    && rm -rf /var/lib/apt/lists/*

# Set up working directory
WORKDIR /app

# Set Tizen Studio environment variables
ENV TIZEN_STUDIO_VERSION=5.5
ENV TIZEN_STUDIO_HOME=/tizen-studio
ENV TIZEN_STUDIO_DATA=/tizen-studio-data

# Note: Tizen Studio installer must be downloaded manually due to licensing and download restrictions
# The installer can be downloaded from: https://developer.tizen.org/development/tizen-studio/download
# or https://developer.samsung.com/smarttv/develop/getting-started/setting-up-sdk/installing-tv-sdk.html
#
# To build this image with Tizen Studio, you have two options:
#
# Option 1: Download and place the installer in the build context
#   1. Download web-cli_Tizen_Studio_X.X_ubuntu-64.bin from the official Tizen website
#   2. Place it in the same directory as this Dockerfile
#   3. Uncomment the COPY and RUN commands below
#   4. Build: docker build -t jellyfin-tizen:latest .
#
# Option 2: Use pre-installed Tizen CLI tools (mount from host)
#   1. Install Tizen Studio on your host system
#   2. Mount it when running the container:
#      docker run -v /path/to/tizen-studio:/tizen-studio ...
#
# Uncomment these lines if you have the installer file:
# COPY web-cli_Tizen_Studio_*.bin /tmp/tizen-installer.bin
# RUN chmod +x /tmp/tizen-installer.bin && \
#     /tmp/tizen-installer.bin --accept-license --no-java-check ${TIZEN_STUDIO_HOME} && \
#     rm /tmp/tizen-installer.bin

# For now, create a placeholder directory structure
# Users will need to either mount tizen-studio or install it manually in the container
RUN mkdir -p ${TIZEN_STUDIO_HOME}/tools/ide/bin && \
    mkdir -p ${TIZEN_STUDIO_HOME}/tools && \
    mkdir -p ${TIZEN_STUDIO_HOME}/package-manager

# Add Tizen Studio tools to PATH (will work when Tizen Studio is mounted or installed)
ENV PATH="${TIZEN_STUDIO_HOME}/tools/ide/bin:${TIZEN_STUDIO_HOME}/tools:${PATH}"

# Create installation script that users can run inside the container
RUN echo '#!/bin/bash\n\
echo "Tizen Studio Installation Script"\n\
echo "================================"\n\
echo ""\n\
echo "Please download the Tizen Studio CLI installer from:"\n\
echo "https://developer.tizen.org/development/tizen-studio/download"\n\
echo "or"\n\
echo "https://developer.samsung.com/smarttv/develop/getting-started/setting-up-sdk/installing-tv-sdk.html"\n\
echo ""\n\
echo "Then run this script with the installer path:"\n\
echo "  install-tizen.sh /path/to/web-cli_Tizen_Studio_X.X_ubuntu-64.bin"\n\
echo ""\n\
if [ -f "$1" ]; then\n\
  chmod +x "$1"\n\
  "$1" --accept-license --no-java-check /tizen-studio\n\
  echo ""\n\
  echo "Installing required packages..."\n\
  /tizen-studio/package-manager/package-manager-cli.bin install \\\n\
    NativeToolchain-Gcc-9.2 \\\n\
    TV-Samsung-Certificate-Extension-1.0 \\\n\
    CERT-ADD-ON \\\n\
    TV-Extensions-5.5 \\\n\
    --accept-license --no-java-check\n\
  echo ""\n\
  echo "Tizen Studio installation complete!"\n\
else\n\
  echo "Error: Installer file not found at: $1"\n\
  exit 1\n\
fi\n\
' > /usr/local/bin/install-tizen.sh && chmod +x /usr/local/bin/install-tizen.sh

# Set up SDB (Smart Development Bridge) configuration
RUN mkdir -p /root/.sdb && echo "HostPackaging=on" > /root/.sdb/sdb.conf

# Create directory for certificates
RUN mkdir -p /root/tizen-studio-data/keystore

# Copy package files for dependency installation
COPY package*.json ./

# Install Node.js dependencies
RUN npm ci --no-audit

# Set up volume mount points
VOLUME ["/app", "/root/tizen-studio-data"]

# Default command shows help
CMD ["sh", "-c", "echo '=== Jellyfin Tizen Build Environment ===' && \
     echo '' && \
     echo 'This Docker image contains all necessary tools to build Jellyfin for Samsung Smart TVs.' && \
     echo '' && \
     echo 'IMPORTANT: Tizen Studio CLI must be installed first!' && \
     echo '' && \
     echo 'Option 1: Download and install Tizen Studio in the container:' && \
     echo '  1. Download from: https://developer.tizen.org/development/tizen-studio/download' && \
     echo '  2. Run: install-tizen.sh /path/to/installer.bin' && \
     echo '' && \
     echo 'Option 2: Mount pre-installed Tizen Studio from host:' && \
     echo '  docker run -v /path/to/tizen-studio:/tizen-studio ...' && \
     echo '' && \
     echo 'After Tizen Studio is available:' && \
     echo '  - Build WGT: See /app/DOCKER.md for detailed instructions' && \
     echo '  - Connect to TV: sdb connect <TV_IP>' && \
     echo '  - Install: tizen install -n Jellyfin.wgt -t <DEVICE_NAME>' && \
     echo '' && \
     echo 'For detailed instructions, see /app/DOCKER.md' && \
     /bin/bash"]
