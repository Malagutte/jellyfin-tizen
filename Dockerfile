# Dockerfile for building Jellyfin Tizen app for Samsung Smart TVs
# This image includes all necessary tools to build and deploy to Samsung TVs

FROM node:20-bullseye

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
    libpython2.7 \
    python2.7 \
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

# Download and install Tizen Studio CLI
ENV TIZEN_STUDIO_VERSION=5.5
ENV TIZEN_STUDIO_HOME=/tizen-studio
ENV TIZEN_STUDIO_DATA=/tizen-studio-data

# Download Tizen Studio CLI installer
RUN wget -q http://download.tizen.org/sdk/Installer/tizen-studio_${TIZEN_STUDIO_VERSION}/web-cli_Tizen_Studio_${TIZEN_STUDIO_VERSION}_ubuntu-64.bin -O /tmp/tizen-installer.bin \
    && chmod +x /tmp/tizen-installer.bin

# Install Tizen Studio CLI in non-interactive mode
RUN /tmp/tizen-installer.bin --accept-license --no-java-check ${TIZEN_STUDIO_HOME} \
    && rm /tmp/tizen-installer.bin

# Install required Tizen packages (TV extensions, certificate manager, etc.)
RUN ${TIZEN_STUDIO_HOME}/package-manager/package-manager-cli.bin install \
    NativeToolchain-Gcc-9.2 \
    TV-Samsung-Certificate-Extension-1.0 \
    CERT-ADD-ON \
    TV-Extensions-5.5 \
    --accept-license --no-java-check

# Add Tizen Studio tools to PATH
ENV PATH="${TIZEN_STUDIO_HOME}/tools/ide/bin:${TIZEN_STUDIO_HOME}/tools:${PATH}"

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
     echo 'Quick Start:' && \
     echo '  1. Build Jellyfin Web:' && \
     echo '     - Clone jellyfin-web repository' && \
     echo '     - Run: npm ci --no-audit' && \
     echo '     - Run: USE_SYSTEM_FONTS=1 npm run build:production' && \
     echo '' && \
     echo '  2. Build Tizen app:' && \
     echo '     - Mount jellyfin-web/dist to /jellyfin-web in container' && \
     echo '     - Run: JELLYFIN_WEB_DIR=/jellyfin-web npm ci --no-audit' && \
     echo '' && \
     echo '  3. Build WGT package:' && \
     echo '     - Run: tizen build-web -e \".*\" -e gulpfile.babel.js -e README.md -e \"node_modules/*\" -e \"package*.json\" -e \"yarn.lock\"' && \
     echo '     - Run: tizen package -t wgt -o . -- .buildResult' && \
     echo '' && \
     echo '  4. Deploy to TV:' && \
     echo '     - Connect: sdb connect <TV_IP>' && \
     echo '     - Install: tizen install -n Jellyfin.wgt -t <DEVICE_NAME>' && \
     echo '' && \
     echo 'For detailed instructions, see README.md' && \
     /bin/bash"]
