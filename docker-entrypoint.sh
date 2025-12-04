#!/bin/bash
set -e

# Fix permissions for mounted volumes
mkdir -p /workspace/frappe-bench/logs /workspace/frappe-bench/sites
chown -R frappe:frappe /workspace/frappe-bench/logs /workspace/frappe-bench/sites 2>/dev/null || true

# Ensure vendored JS libraries exist (they are required for bench build)
cd /workspace/frappe-bench
FRAPPE_LIB_DIR="apps/frappe/frappe/public/js/lib"
if [ ! -d "$FRAPPE_LIB_DIR" ] || [ -z "$(ls -A "$FRAPPE_LIB_DIR" 2>/dev/null)" ]; then
  echo "Populating frappe/public/js/lib from upstream (version-15)..."
  tmp_dir=$(mktemp -d)
  git clone --depth 1 --branch version-15 https://github.com/frappe/frappe.git "$tmp_dir" >/dev/null 2>&1
  mkdir -p "$FRAPPE_LIB_DIR"
  cp -a "$tmp_dir/frappe/public/js/lib/." "$FRAPPE_LIB_DIR"/
  rm -rf "$tmp_dir"
  chown -R frappe:frappe "$FRAPPE_LIB_DIR"
fi

# Ensure Python dependencies are installed (needed when apps are mounted as volumes)
# Check if orjson is installed as a proxy for whether dependencies are installed
if ! ./env/bin/python -c "import orjson" 2>/dev/null; then
  echo "========================================="
  echo "Python dependencies missing. Installing apps..."
  echo "========================================="
  
  # Install frappe (it should exist from bench init or base image)
  if [ -d "apps/frappe" ] && [ -f "apps/frappe/pyproject.toml" ]; then
    echo "Installing frappe..."
    gosu frappe bash -c "cd /workspace/frappe-bench && ./env/bin/pip install --no-cache-dir -e ./apps/frappe" 2>&1
    FRAppe_INSTALL_STATUS=$?
  else
    echo "WARNING: apps/frappe directory not found or incomplete"
    FRAppe_INSTALL_STATUS=1
  fi
  
  # Install erpnext
  if [ -d "apps/erpnext" ] && [ -f "apps/erpnext/pyproject.toml" ]; then
    echo "Installing erpnext..."
    gosu frappe bash -c "cd /workspace/frappe-bench && ./env/bin/pip install --no-cache-dir -e ./apps/erpnext" 2>&1
    ERPNEXT_INSTALL_STATUS=$?
  else
    echo "WARNING: apps/erpnext directory not found or incomplete"
    ERPNEXT_INSTALL_STATUS=1
  fi
  
  # Install hrms
  if [ -d "apps/hrms" ] && [ -f "apps/hrms/pyproject.toml" ]; then
    echo "Installing hrms..."
    gosu frappe bash -c "cd /workspace/frappe-bench && ./env/bin/pip install --no-cache-dir -e ./apps/hrms" 2>&1
    HRMS_INSTALL_STATUS=$?
  else
    echo "WARNING: apps/hrms directory not found or incomplete"
    HRMS_INSTALL_STATUS=1
  fi
  
  echo "Verifying orjson installation..."
  if ./env/bin/python -c "import orjson" 2>/dev/null; then
    echo "✓ orjson successfully installed"
  else
    echo "✗ ERROR: orjson installation failed!"
    echo "Attempting to install orjson directly..."
    gosu frappe bash -c "cd /workspace/frappe-bench && ./env/bin/pip install --no-cache-dir orjson~=3.11.3" 2>&1
    if ./env/bin/python -c "import orjson" 2>/dev/null; then
      echo "✓ orjson installed directly"
    else
      echo "✗ CRITICAL: orjson installation failed even with direct install"
    fi
  fi
  echo "========================================="
fi

# Re-enable exit on error
set -e

# Install node_modules if missing (needed when apps are mounted as volumes)
# This ensures all services have node_modules available
if [ ! -d "apps/frappe/node_modules" ]; then
  echo "Installing node_modules for frappe..."
  gosu frappe bash -c "cd apps/frappe && yarn install"
fi
if [ -d "apps/hrms" ] && [ ! -d "apps/hrms/node_modules" ] && [ -f "apps/hrms/package.json" ]; then
  echo "Installing node_modules for hrms..."
  gosu frappe bash -c "cd apps/hrms && yarn install"
fi
if [ ! -d "apps/erpnext/node_modules" ]; then
  echo "Installing node_modules for erpnext..."
  gosu frappe bash -c "cd apps/erpnext && yarn install"
fi
# /Users/apple/hrms_new/docker-entrypoint.sh
# if [ -d "apps/hrms/frontend" ] && [ ! -d "apps/hrms/frontend/node_modules" ] && [ -f "apps/hrms/frontend/package.json" ]; then
#   echo "Installing node_modules for hrms frontend..."
#   gosu frappe bash -c "cd apps/hrms/frontend && yarn install"
# fi

# Execute the command as frappe user
exec gosu frappe "$@"
