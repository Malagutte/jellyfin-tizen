# Docker Build Guide for Jellyfin Tizen

This guide explains how to use Docker to build and deploy Jellyfin for Samsung Smart TVs (Tizen).

## Important Note

Due to licensing and download restrictions, the Tizen Studio CLI installer cannot be automatically downloaded in the Docker image. You have two options:

1. **Download and install Tizen Studio inside the container** (Recommended for first-time users)
2. **Mount pre-installed Tizen Studio from your host system** (For users who already have it installed)

## Prerequisites

- Docker installed on your system
- Docker Compose (optional, but recommended)
- Samsung Smart TV with Developer Mode enabled
- Network connectivity between your computer and TV
- Tizen Studio CLI installer (download from [official site](https://developer.tizen.org/development/tizen-studio/download))

## Quick Start

### Step 1: Build the Docker Image

```bash
docker build -t jellyfin-tizen:latest .
```

Or using Docker Compose:
```bash
docker-compose build
```

### Step 2: Install Tizen Studio

You have two options:

#### Option A: Install Tizen Studio Inside Container (Recommended)

1. **Download Tizen Studio CLI installer:**
   - Go to https://developer.tizen.org/development/tizen-studio/download
   - Download: `web-cli_Tizen_Studio_X.X_ubuntu-64.bin` (where X.X is version 4.6 or higher)

2. **Start the container with the installer mounted:**
   ```bash
   docker run -it --rm \
     -v $(pwd):/app \
     -v /path/to/downloaded/installer:/installer \
     -v tizen-data:/root/tizen-studio-data \
     --network host \
     jellyfin-tizen:latest
   ```

3. **Inside the container, run the installation script:**
   ```bash
   install-tizen.sh /installer/web-cli_Tizen_Studio_X.X_ubuntu-64.bin
   ```

   This will:
   - Install Tizen Studio to `/tizen-studio`
   - Install required TV extensions and certificate manager
   - Configure the environment

#### Option B: Mount Existing Tizen Studio

If you already have Tizen Studio installed on your host:

```bash
docker run -it --rm \
  -v $(pwd):/app \
  -v /path/to/your/tizen-studio:/tizen-studio \
  -v tizen-data:/root/tizen-studio-data \
  --network host \
  jellyfin-tizen:latest
```

### Step 3: Using the Container

Once Tizen Studio is available, you can use all tizen commands:

```bash
# Check Tizen CLI is working
tizen version

# Check SDB is working
sdb version
```

## Building Jellyfin for Tizen

Once inside the container, follow these steps:

### Step 1: Prepare Jellyfin Web

First, you need to build Jellyfin Web on your host machine or in a separate container:

```bash
# Clone jellyfin-web (outside container, on your host)
git clone -b release-10.10.z https://github.com/jellyfin/jellyfin-web.git
cd jellyfin-web

# Install dependencies and build
npm ci --no-audit
USE_SYSTEM_FONTS=1 npm run build:production
```

### Step 2: Build Tizen App (Inside Container)

Mount the jellyfin-web dist directory and build the Tizen app:

```bash
# If jellyfin-web/dist is at ../jellyfin-web/dist relative to this repo
JELLYFIN_WEB_DIR=../jellyfin-web/dist npm ci --no-audit
```

Or modify docker-compose.yml to mount jellyfin-web/dist:
```yaml
volumes:
  - .:/app
  - /absolute/path/to/jellyfin-web/dist:/jellyfin-web
```

Then run:
```bash
JELLYFIN_WEB_DIR=/jellyfin-web npm ci --no-audit
```

### Step 3: Set Up Certificates

Before building the WGT package, you need to create certificates:

#### Option A: Create a Tizen Certificate (Simpler)

```bash
# Create certificate profile
tizen certificate -a MyTizenApp -p 1234 -c US -s Seoul -ct Seoul -o Tizen -n Developer -e developer@example.com

# Create security profile
tizen security-profiles add -n MyProfile -a /root/tizen-studio-data/keystore/author/author.p12 -p 1234

# Set active profile
tizen security-profiles set-active -n MyProfile
```

#### Option B: Create a Samsung Certificate (Required for some TVs)

For Samsung certificates, you need to:
1. Register a Samsung account at https://account.samsung.com/
2. Generate certificates through Samsung Developer site or Tizen Studio GUI (not available in Docker)
3. Copy the certificate files to the container

You can mount your existing Samsung certificates:
```bash
docker run -it --rm \
  -v $(pwd):/app \
  -v /path/to/SamsungCertificate:/root/SamsungCertificate \
  -v tizen-data:/root/tizen-studio-data \
  --network host \
  jellyfin-tizen:latest
```

### Step 4: Build WGT Package

```bash
# Build the web application
tizen build-web -e ".*" -e gulpfile.babel.js -e README.md -e "node_modules/*" -e "package*.json" -e "yarn.lock"

# Package as WGT
tizen package -t wgt -o . -- .buildResult
```

You should now have `Jellyfin.wgt` in your current directory.

## Deploying to Samsung TV

### Step 1: Enable Developer Mode on TV

1. On your Samsung TV, go to Apps
2. Enter "12345" using the remote to open Developer Mode menu
3. Enable Developer Mode
4. Enter your computer's IP address
5. Restart the TV

### Step 2: Connect to TV

```bash
# Connect via SDB (Smart Development Bridge)
sdb connect <YOUR_TV_IP>

# Verify connection
sdb devices
```

### Step 3: Install App on TV

```bash
# For Tizen certificate
tizen install -n Jellyfin.wgt -t <DEVICE_NAME>

# For Samsung certificate, first permit installation
tizen install-permit -t <DEVICE_NAME>
# Then install
tizen install -n Jellyfin.wgt -t <DEVICE_NAME>
```

Replace `<DEVICE_NAME>` with the device name from `sdb devices` output.

## Troubleshooting

### Connection Issues

If you can't connect to the TV:
- Ensure TV and computer are on the same network
- Check firewall settings
- Verify Developer Mode is enabled on TV
- Try restarting the TV and reconnecting

### Certificate Issues

If you get certificate errors:
- Ensure you've created and set an active security profile
- For Samsung certificates, verify they're properly placed in the container
- Check that certificate hasn't expired

### Build Issues

If the build fails:
- Ensure jellyfin-web is properly built and mounted
- Check that all Node.js dependencies are installed
- Verify you have enough disk space

### SDB Connection Issues

If `sdb connect` fails:
- Use `--network host` when running Docker (allows direct network access)
- Alternatively, use bridge networking with proper port forwarding:
  ```bash
  docker run -it --rm \
    -v $(pwd):/app \
    -p 26101:26101 \
    jellyfin-tizen:latest
  ```

## Advanced Usage

### Keeping Certificates Between Builds

Certificates are stored in the `tizen-data` volume, which persists between container runs.

To back up your certificates:
```bash
docker run --rm -v tizen-data:/data -v $(pwd):/backup alpine tar czf /backup/tizen-data-backup.tar.gz -C /data .
```

To restore:
```bash
docker run --rm -v tizen-data:/data -v $(pwd):/backup alpine tar xzf /backup/tizen-data-backup.tar.gz -C /data
```

### Building for Multiple Devices

If you need to install on multiple TVs:
1. Create a Samsung certificate with all device UIDs
2. Use the Samsung certificate to build the WGT
3. The same WGT can be installed on all registered devices

### Debugging

To debug the app on TV:
```bash
# Enable web inspector
sdb shell "0 debug <APP_ID>"

# Then navigate to http://<TV_IP>:9999 in your browser
```

## Docker Image Details

The image includes:
- Node.js 20 (LTS)
- Tizen Studio 5.5 CLI tools
- TV Extensions for Tizen 5.5
- Samsung Certificate Extension
- Certificate Manager tools
- SDB (Smart Development Bridge)
- All necessary system dependencies

## Resources

- [Official Jellyfin Tizen Repository](https://github.com/jellyfin/jellyfin-tizen)
- [Samsung Smart TV Developer Guide](https://developer.samsung.com/smarttv/develop/getting-started/quick-start-guide.html)
- [Tizen Studio Documentation](https://developer.tizen.org/development/tizen-studio/download)
- [Jellyfin Project](https://jellyfin.org)
