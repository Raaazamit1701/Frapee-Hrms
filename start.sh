#!/bin/bash
set -e

# Ensure Python output is unbuffered for Docker logs
export PYTHONUNBUFFERED=1

cd /workspace/frappe-bench

# Update common_site_config.json with Docker settings
cat > sites/common_site_config.json <<EOF
{
 "background_workers": 1,
 "db_host": "mariadb",
 "db_port": "3306",
 "db_type": "mariadb",
 "developer_mode": true,
 "gunicorn_workers": 4,
 "ignore_csrf": 1,
 "redis_cache": "redis://redis-cache:6379",
 "redis_queue": "redis://redis-queue:6379",
 "redis_socketio": "redis://redis-socketio:6379",
 "serve_default_site": true,
 "default_site": "hrms.local",
 "socketio_port": 9000,
 "webserver_port": 8000
}
EOF

# Create site if it doesn't exist
if [ ! -d sites/hrms.local ]; then
  echo "Creating new site: hrms.local"
  bench new-site hrms.local \
    --mariadb-root-password admin \
    --admin-password ${ADMIN_PASSWORD:-admin} \
    --mariadb-user-host-login-scope '%' \
    --force
  
    echo "Installing erpnext..."
  bench --site hrms.local install-app erpnext
  
  echo "Installing hrms..."
  bench --site hrms.local install-app hrms
else
  # Check if site can connect to database, if not, recreate it
  echo "Checking database connection for existing site..."
  if ! bench --site hrms.local mariadb -e "SELECT 1" >/dev/null 2>&1; then
    echo "Database connection failed. Recreating site with correct credentials..."
    echo "WARNING: This will delete all site data. Press Ctrl+C within 5 seconds to cancel..."
    sleep 5
    rm -rf sites/hrms.local
    bench new-site hrms.local \
      --mariadb-root-password admin \
      --admin-password ${ADMIN_PASSWORD:-admin} \
      --mariadb-user-host-login-scope '%' \
      --force
    
    echo "Installing erpnext..."
    bench --site hrms.local install-app erpnext
    
    echo "Installing hrms..."
    bench --site hrms.local install-app hrms
  fi
fi

# Run migrations
echo "Running migrations..."
bench --site hrms.local migrate

# Install node_modules if missing (needed when apps are mounted as volumes)
echo "Checking node_modules..."
if [ ! -d "apps/frappe/node_modules" ]; then
  echo "Installing node_modules for frappe..."
  cd apps/frappe && yarn install && cd ../..
fi
if [ -d "apps/hrms" ] && [ ! -d "apps/hrms/node_modules" ] && [ -f "apps/hrms/package.json" ]; then
  echo "Installing node_modules for hrms..."
  cd apps/hrms && yarn install && cd ../..
fi
if [ -d "apps/hrms/frontend" ] && [ ! -d "apps/hrms/frontend/node_modules" ] && [ -f "apps/hrms/frontend/package.json" ]; then
  echo "Installing node_modules for hrms frontend..."
  cd apps/hrms/frontend && yarn install && cd ../../..
fi

# Build assets if they don't exist
echo "Checking if assets need to be built..."
if [ ! -d "sites/hrms.local/assets" ] || [ -z "$(ls -A sites/hrms.local/assets 2>/dev/null)" ]; then
  echo "Assets directory is empty or missing. Building assets..."
  bench --site hrms.local build --apps frappe,erpnext,hrms || echo "Asset build failed, but continuing..."
else
  echo "Assets directory exists. Skipping build (watch service will handle updates)..."
  # Check if key asset files exist, if not, build
  if [ ! -f "sites/hrms.local/assets/erpnext-web.bundle.css" ]; then
    echo "Key assets missing. Building assets..."
    bench --site hrms.local build --apps frappe,erpnext,hrms || echo "Asset build failed, but continuing..."
  fi
fi

# Clear cache
echo "Clearing cache..."
bench --site hrms.local clear-cache

# Start the application
echo "Starting Frappe..."
exec bench serve --port 8000
