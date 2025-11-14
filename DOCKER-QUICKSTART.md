# Quick Start Guide - Docker Build for Jellyfin Tizen

This is a quick reference guide. For detailed instructions, see [DOCKER.md](DOCKER.md).

## Prerequisites

1. Docker installed
2. Download Tizen Studio CLI from: https://developer.tizen.org/development/tizen-studio/download
   - Get: `web-cli_Tizen_Studio_X.X_ubuntu-64.bin` (version 4.6 or higher)

## Steps

### 1. Build Docker Image

```bash
./build-docker.sh build-image
# or: docker build -t jellyfin-tizen:latest .
```

### 2. Install Tizen Studio in Container

```bash
export TIZEN_INSTALLER=/path/to/web-cli_Tizen_Studio_X.X_ubuntu-64.bin
./build-docker.sh install-tizen
```

### 3. Build Jellyfin Web

On your host machine (not in Docker):

```bash
git clone -b release-10.10.z https://github.com/jellyfin/jellyfin-web.git
cd jellyfin-web
npm ci --no-audit
USE_SYSTEM_FONTS=1 npm run build:production
```

### 4. Build Jellyfin Tizen WGT

```bash
export JELLYFIN_WEB_DIR=/absolute/path/to/jellyfin-web/dist
./build-docker.sh build-wgt
```

This will create `Jellyfin.wgt` in the current directory.

### 5. Deploy to Samsung TV

**Enable Developer Mode on TV:**
1. Open Apps on TV
2. Enter "12345" on remote
3. Enable Developer Mode
4. Enter your PC IP address
5. Restart TV

**Connect and Install:**

```bash
export TV_IP=192.168.1.xxx
./build-docker.sh connect-tv

export DEVICE_NAME=<name_from_sdb_devices>
./build-docker.sh install-tv
```

## Alternative: Use Helper Script

The `build-docker.sh` script simplifies all operations:

```bash
# Show help
./build-docker.sh help

# Build image
./build-docker.sh build-image

# Install Tizen Studio
TIZEN_INSTALLER=/path/to/installer.bin ./build-docker.sh install-tizen

# Open interactive shell
./build-docker.sh shell

# Build WGT
JELLYFIN_WEB_DIR=/path/to/jellyfin-web/dist ./build-docker.sh build-wgt

# Connect to TV
TV_IP=192.168.1.xxx ./build-docker.sh connect-tv

# List devices
./build-docker.sh devices

# Install to TV
DEVICE_NAME=UE65NU7400 ./build-docker.sh install-tv
```

## Alternative: If You Already Have Tizen Studio Installed

If you already have Tizen Studio installed on your host:

```bash
export TIZEN_STUDIO_DIR=/path/to/your/tizen-studio
export JELLYFIN_WEB_DIR=/path/to/jellyfin-web/dist
./build-docker.sh shell

# Inside the container:
JELLYFIN_WEB_DIR=/jellyfin-web npm ci --no-audit
tizen build-web -e ".*" -e gulpfile.babel.js -e README.md -e "node_modules/*" -e "package*.json" -e "yarn.lock"
tizen package -t wgt -o . -- .buildResult
```

## Troubleshooting

### Can't connect to TV
- Ensure TV and PC are on same network
- Verify Developer Mode is enabled
- Check firewall settings

### Tizen commands not found
- Make sure Tizen Studio is installed in container or mounted
- Run: `install-tizen.sh /path/to/installer.bin` inside container

### Certificate errors
- Create certificate: `tizen certificate -a MyApp -p 1234 ...`
- Create profile: `tizen security-profiles add -n MyProfile ...`
- Set active: `tizen security-profiles set-active -n MyProfile`

See [DOCKER.md](DOCKER.md) for detailed troubleshooting and advanced usage.
