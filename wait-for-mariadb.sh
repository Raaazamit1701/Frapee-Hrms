#!/bin/bash
set -e

# Wait for MariaDB to be ready
echo "Waiting for MariaDB to be ready..."
until mysqladmin ping -h mariadb -u root -padmin --silent; do
  echo "MariaDB is unavailable - sleeping"
  sleep 2
done

echo "MariaDB is ready!"

