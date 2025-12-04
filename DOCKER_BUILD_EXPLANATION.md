# Deep Dive: Docker Image Creation for HRMS Application

## Overview
This document explains in detail how the Docker image for the HRMS (Human Resource Management System) application is built. The image is based on Frappe Framework and includes ERPNext and HRMS apps.

---

## 1. Build Context and Base Image

### Build Context
When you run `docker-compose build`, Docker uses the current directory (`.`) as the build context. This means all files in `/Users/apple/hrms_new/` are available during the build process.

### Base Image: `frappe/bench:latest`
```dockerfile
FROM frappe/bench:latest
```

**What this provides:**
- Pre-configured Frappe Bench environment
- Python 3.x with virtual environment setup
- Node.js and Yarn for frontend dependencies
- Frappe CLI tools (`bench` command)
- User `frappe` with proper permissions
- All system dependencies for running Frappe applications

**Why use this base image?**
- Saves time: No need to install Python, Node.js, or configure the environment manually
- Best practices: Maintained by Frappe team with security updates
- Consistency: Ensures all Frappe apps run in the same environment

---

## 2. Environment Configuration

```dockerfile
ENV NODE_OPTIONS="--max-old-space-size=4096"
```

**Purpose:**
- Sets Node.js memory limit to 4GB
- Prevents "out of memory" errors during asset building
- Required for large applications like ERPNext and HRMS

---

## 3. System Dependencies Installation (Root User)

```dockerfile
USER root

RUN apt-get update && apt-get install -y \
    mariadb-client \
    default-libmysqlclient-dev \
    pkg-config \
    python3-dev \
    build-essential \
    redis-tools \
    gosu \
    python3-pip \
    && rm -rf /var/lib/apt/lists/*
```

**Step-by-step breakdown:**

1. **`USER root`**: Switch to root user to install system packages

2. **`apt-get update`**: Updates package list from repositories

3. **Package installation:**
   - **`mariadb-client`**: Command-line tools to connect to MariaDB/MySQL
   - **`default-libmysqlclient-dev`**: Development headers for MySQL client library
     - **Critical**: Required to compile `mysqlclient` Python package (provides `MySQLdb` module)
   - **`pkg-config`**: Helper tool for compiling software
     - **Critical**: Required by `mysqlclient` to find library paths
   - **`python3-dev`**: Python development headers
     - **Critical**: Required to compile Python C extensions (like `mysqlclient`, `orjson`)
   - **`build-essential`**: Essential build tools (gcc, make, etc.)
     - **Critical**: Required to compile any C/C++ code
   - **`redis-tools`**: Redis command-line utilities
   - **`gosu`**: Allows running commands as another user (safer than `su`)
   - **`python3-pip`**: Python package installer

4. **`rm -rf /var/lib/apt/lists/*`**: Cleans up package lists to reduce image size

**Why these packages?**
- Without `default-libmysqlclient-dev`, `pkg-config`, `python3-dev`, and `build-essential`, the `mysqlclient` package cannot compile, causing `ModuleNotFoundError: No module named 'MySQLdb'`

---

## 4. Python Package Installation (Root User)

```dockerfile
RUN pip3 install --no-cache-dir watchdog
```

**Purpose:**
- Installs `watchdog` Python package system-wide
- Used for file watching and hot-reloading during development
- `--no-cache-dir`: Reduces image size by not storing pip cache

---

## 5. Workspace Setup

```dockerfile
WORKDIR /workspace
RUN chown -R frappe:frappe /workspace

USER frappe
```

**What happens:**
1. Sets working directory to `/workspace`
2. Changes ownership to `frappe` user (for security)
3. Switches to `frappe` user for all subsequent operations

**Why switch to frappe user?**
- Security: Applications shouldn't run as root
- Frappe expects to run as `frappe` user
- Prevents permission issues

---

## 6. Bench Initialization

```dockerfile
RUN bench init --skip-redis-config-generation --frappe-branch version-15 frappe-bench
```

**What this does:**
1. **`bench init`**: Initializes a new Frappe bench
   - Creates directory structure: `frappe-bench/`
   - Sets up Python virtual environment: `frappe-bench/env/`
   - Clones Frappe framework from GitHub (version-15 branch)
   - Installs Frappe's Python dependencies
   - Configures bench settings

2. **`--skip-redis-config-generation`**: 
   - Skips creating Redis config files
   - We'll configure Redis via docker-compose environment variables

3. **`--frappe-branch version-15`**: 
   - Uses Frappe version 15 (stable release)
   - Ensures compatibility with ERPNext and HRMS

**Result:**
```
/workspace/frappe-bench/
├── apps/
│   └── frappe/          # Frappe framework (cloned from GitHub)
├── sites/               # Site configurations and data
├── env/                 # Python virtual environment
├── logs/                # Application logs
└── config/              # Bench configuration
```

---

## 7. Application Installation

```dockerfile
WORKDIR /workspace/frappe-bench

# Copy apps into the bench
COPY --chown=frappe:frappe apps/erpnext /workspace/frappe-bench/apps/erpnext  
COPY --chown=frappe:frappe apps/hrms /workspace/frappe-bench/apps/hrms
```

**What happens:**
1. Changes working directory to the bench
2. Copies ERPNext and HRMS apps from build context
3. `--chown=frappe:frappe`: Sets correct ownership

**Note:** Frappe app is NOT copied because:
- It's already cloned during `bench init`
- It comes from the base image or is cloned from GitHub

**File structure after copy:**
```
/workspace/frappe-bench/apps/
├── frappe/      # From bench init
├── erpnext/     # Copied from build context
└── hrms/        # Copied from build context
```

---

## 8. Python Dependencies Installation

```dockerfile
RUN ./env/bin/pip install --no-cache-dir -e ./apps/frappe && \
    ./env/bin/pip install --no-cache-dir -e ./apps/erpnext && \
    ./env/bin/pip install --no-cache-dir -e ./apps/hrms
```

**Step-by-step:**

1. **`./env/bin/pip`**: Uses pip from the virtual environment (not system pip)

2. **`-e` flag**: Editable/development mode
   - Installs packages in "editable" mode
   - Changes to source code are immediately reflected
   - Creates symlinks instead of copying files

3. **Installation process for each app:**
   - Reads `pyproject.toml` or `setup.py` from the app directory
   - Installs all dependencies listed in the file
   - For Frappe: Installs `orjson`, `mysqlclient`, `redis`, `gunicorn`, etc.
   - For ERPNext: Installs additional dependencies like `pandas`, `rapidfuzz`, etc.
   - For HRMS: Installs HRMS-specific dependencies

4. **Why `--no-cache-dir`?**
   - Reduces Docker image size
   - Pip cache is not needed in the final image

**Critical dependencies installed:**
- **`mysqlclient==2.2.7`**: Python MySQL connector (requires build tools from step 3)
- **`orjson~=3.11.3`**: Fast JSON library
- **`redis~=6.2.0`**: Redis client
- **`gunicorn`**: WSGI HTTP server
- And 100+ other dependencies

---

## 9. Node.js Dependencies Installation

```dockerfile
RUN cd apps/frappe && yarn install && \
    cd ../hrms && yarn install && \
    cd ../erpnext && yarn install
```

**What happens:**
1. For each app, runs `yarn install`
2. Reads `package.json` and installs all JavaScript dependencies
3. Creates `node_modules/` directory in each app

**Dependencies installed:**
- **Frappe**: React, Vue.js, Socket.IO client, build tools (esbuild, webpack)
- **ERPNext**: ERPNext-specific frontend libraries
- **HRMS**: HRMS frontend components and dependencies

**Why needed?**
- Frontend assets (CSS, JS) need to be built
- Development tools require these packages
- Runtime JavaScript code depends on these libraries

---

## 10. App Registration

```dockerfile
RUN printf "frappe\nerpnext\nhrms\n" > sites/apps.txt
```

**Purpose:**
- Creates `apps.txt` file listing installed apps
- Frappe uses this to know which apps are available
- Format: One app name per line

**File content:**
```
frappe
erpnext
hrms
```

---

## 11. Scripts and Entrypoint Setup

```dockerfile
USER root

COPY docker-entrypoint.sh /usr/local/bin/
COPY start.sh /workspace/frappe-bench/
COPY reload-doc-watcher.py /workspace/frappe-bench/

RUN chmod +x /usr/local/bin/docker-entrypoint.sh /workspace/frappe-bench/start.sh /workspace/frappe-bench/reload-doc-watcher.py && \
    chown frappe:frappe /workspace/frappe-bench/start.sh /workspace/frappe-bench/reload-doc-watcher.py
```

**What happens:**
1. Switches back to root (to copy files and set permissions)
2. Copies three scripts:
   - **`docker-entrypoint.sh`**: Runs on every container start
   - **`start.sh`**: Main startup script
   - **`reload-doc-watcher.py`**: Watches for DocType changes
3. Makes scripts executable (`chmod +x`)
4. Sets ownership to frappe user

---

## 12. Directory Creation and Permissions

```dockerfile
RUN mkdir -p /workspace/frappe-bench/logs /workspace/frappe-bench/sites && \
    chown -R frappe:frappe /workspace/frappe-bench
```

**Purpose:**
- Creates directories for logs and sites
- Ensures frappe user owns everything
- Prevents permission errors at runtime

---

## 13. Port Exposure

```dockerfile
EXPOSE 8000 9000
```

**Ports:**
- **8000**: HTTP web server (Frappe backend)
- **9000**: Socket.IO server (real-time updates)

**Note:** `EXPOSE` doesn't actually publish ports, it's documentation. Ports are published in `docker-compose.yml`.

---

## 14. Entrypoint and Command

```dockerfile
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["/workspace/frappe-bench/start.sh"]
```

**How it works:**
1. **ENTRYPOINT**: Always runs first when container starts
   - `docker-entrypoint.sh` handles:
     - Permission fixes
     - Dependency checks
     - Node modules installation (if mounted as volumes)

2. **CMD**: Default command if none specified
   - `start.sh` handles:
     - Site creation/verification
     - Database migrations
     - Asset building
     - Starting the web server

**Execution flow:**
```
Container Start
    ↓
docker-entrypoint.sh (runs first)
    ↓
start.sh (default command)
    ↓
bench serve (starts web server)
```

---

## 15. Image Layers and Caching

Docker builds images in layers. Each `RUN`, `COPY`, etc. creates a new layer.

**Layer structure:**
1. Base image layers (from `frappe/bench:latest`)
2. System packages layer
3. Python packages layer
4. Bench init layer
5. App copy layer
6. Python dependencies layer
7. Node dependencies layer
8. Scripts layer
9. Final configuration layer

**Caching benefits:**
- If you change only `start.sh`, Docker reuses all previous layers
- Only rebuilds from the changed layer onward
- Saves significant build time

---

## 16. Build Process Summary

When you run `docker-compose build`, here's what happens:

```
1. Docker reads Dockerfile
2. Downloads base image (frappe/bench:latest) if not cached
3. Executes each instruction sequentially
4. Creates intermediate containers for each RUN command
5. Commits each step as a new layer
6. Final image: hrms_new-backend:latest
```

**Build time:** ~10-15 minutes (first time)
**Image size:** ~2-3 GB

---

## 17. Runtime Behavior

### When Container Starts:

1. **Entrypoint (`docker-entrypoint.sh`) runs:**
   - Checks if Python dependencies are installed
   - Installs missing dependencies (if apps are mounted as volumes)
   - Checks/installs node_modules
   - Fixes permissions

2. **Start script (`start.sh`) runs:**
   - Creates/verifies site configuration
   - Creates site if it doesn't exist
   - Installs apps into the site
   - Runs database migrations
   - Builds assets (if missing)
   - Starts web server

3. **Web server starts:**
   - Listens on port 8000
   - Serves Frappe/ERPNext/HRMS application
   - Handles HTTP requests

---

## 18. Volume Mounts (Runtime)

In `docker-compose.yml`, apps are mounted as volumes:

```yaml
volumes:
  - ./apps/frappe:/workspace/frappe-bench/apps/frappe
  - ./apps/erpnext:/workspace/frappe-bench/apps/erpnext
  - ./apps/hrms:/workspace/frappe-bench/apps/hrms
```

**What this means:**
- Changes to local `apps/` directory are immediately reflected in container
- Enables hot-reloading during development
- Entrypoint script ensures dependencies are installed even with mounted volumes

---

## 19. Multi-Stage Considerations

**Current setup:** Single-stage build
- Everything is in one image
- Simpler but larger image size

**Potential optimization:** Multi-stage build
- Build stage: Install dependencies, build assets
- Runtime stage: Copy only necessary files
- Reduces final image size

---

## 20. Troubleshooting Build Issues

### Common problems:

1. **`ModuleNotFoundError: No module named 'MySQLdb'`**
   - **Solution:** Ensure `default-libmysqlclient-dev`, `pkg-config`, `python3-dev`, `build-essential` are installed

2. **`ModuleNotFoundError: No module named 'orjson'`**
   - **Solution:** Entrypoint script should auto-install, but can manually install in Dockerfile

3. **Out of memory during build**
   - **Solution:** Increase `NODE_OPTIONS` memory limit or Docker memory allocation

4. **Slow builds**
   - **Solution:** Use Docker layer caching, build only what changed

---

## 21. Best Practices Used

✅ **Security:**
- Runs as non-root user (`frappe`)
- Minimal base image
- No hardcoded secrets

✅ **Performance:**
- Layer caching
- `--no-cache-dir` for pip/yarn
- Cleanup of package lists

✅ **Maintainability:**
- Clear comments
- Logical layer ordering
- Reusable scripts

✅ **Development:**
- Hot-reloading support
- Volume mounts for live editing
- Developer-friendly error messages

---

## 22. Complete Build Command

```bash
docker-compose build backend
```

**What Docker does:**
1. Reads `docker-compose.yml`
2. Finds `backend` service
3. Uses `Dockerfile` in current directory
4. Builds image with tag `hrms_new-backend:latest`
5. Stores image in local Docker registry

**To rebuild from scratch:**
```bash
docker-compose build --no-cache backend
```

---

## Summary

The Docker image creation process:
1. Starts with a pre-configured Frappe base image
2. Installs system build dependencies
3. Initializes a Frappe bench
4. Copies and installs ERPNext and HRMS apps
5. Installs all Python and Node.js dependencies
6. Sets up runtime scripts and entrypoints
7. Creates a production-ready image

The result is a self-contained, portable image that can run the complete HRMS application stack with all dependencies pre-installed.

