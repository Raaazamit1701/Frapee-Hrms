# Docker Setup for Frappe Bench

This directory contains a complete Docker-based development and production environment for Frappe v15 with multiple custom apps.

## Quick Start

1. **Copy environment file:**
   ```bash
   cp .env.example .env
   ```

2. **Edit `.env` file** with your project-specific values:
   - `PROJECT_NAME`: Your project name
   - `SITE_NAME`: Your site name
   - `APPS_LIST`: Comma-separated list of apps (e.g., `frappe,app1,app2,app3`)
   - Database credentials
   - Port configurations

3. **Create required directories:**
   ```bash
   mkdir -p apps sites logs config nginx
   ```

4. **Place your apps in `apps/` directory:**
   ```bash
   apps/
   ├── frappe/          # Frappe framework (will be cloned if not present)
   ├── app1/            # Your custom app 1
   ├── app2/            # Your custom app 2
   └── app3/            # Your custom app 3
   ```

5. **Build and start services:**
   ```bash
   docker-compose build
   docker-compose up -d
   ```

6. **View logs:**
   ```bash
   docker-compose logs -f backend
   ```

## Services

The Docker Compose setup includes the following services:

- **mariadb**: MariaDB 10.6 database
- **redis_cache**: Redis for caching
- **redis_queue**: Redis for background job queues
- **redis_socketio**: Redis for SocketIO pub/sub
- **backend**: Frappe web server (Gunicorn)
- **worker**: Background job worker
- **scheduler**: Scheduled task runner
- **socketio**: SocketIO server for real-time updates
- **watch**: Asset watcher for hot reloading
- **reload_watcher**: DocType reload watcher for development
- **nginx**: Reverse proxy and static file server

## Environment Variables

All configuration is done through environment variables. See `.env.example` for all available options.

### Required Variables

- `PROJECT_NAME`: Project identifier
- `SITE_NAME`: Frappe site name
- `DB_NAME`: Database name
- `DB_USER`: Database user
- `DB_PASSWORD`: Database password
- `ROOT_PASSWORD`: MariaDB root password
- `ADMIN_PASSWORD`: Frappe admin password
- `APPS_LIST`: Comma-separated list of apps

## Hot Reloading

The setup supports hot reloading for:

1. **Assets**: The `watch` service monitors app directories and rebuilds assets automatically
2. **DocTypes**: The `reload_watcher` service monitors DocType files and reloads them automatically
3. **Code**: Python files are automatically reloaded in developer mode

## Building Assets

Assets are built during the Docker build process, not at runtime. To rebuild:

```bash
docker-compose exec backend bench build
```

## Accessing the Application

- **Web Interface**: http://localhost (or your configured NGINX_PORT)
- **Direct Backend**: http://localhost:8000 (or your configured WEBSERVER_PORT)
- **SocketIO**: ws://localhost:9000 (or your configured SOCKETIO_PORT)

## Development Workflow

1. Make changes to your app code in `apps/`
2. Changes are automatically detected and reloaded
3. For DocType changes, the reload watcher automatically reloads them
4. For asset changes, the watch service rebuilds them

## Production Considerations

1. **Set `DEVELOPER_MODE=0`** in production
2. **Use strong passwords** for all credentials
3. **Configure SSL/TLS** in nginx for HTTPS
4. **Set appropriate worker counts** based on your load
5. **Enable database backups** regularly
6. **Monitor logs** for errors

## Troubleshooting

### Services won't start

Check logs:
```bash
docker-compose logs [service_name]
```

### Database connection errors

Ensure MariaDB is healthy:
```bash
docker-compose ps mariadb
```

### Assets not updating

Rebuild assets:
```bash
docker-compose exec backend bench build
```

### Permission errors

The entrypoint script automatically fixes permissions, but if issues persist:
```bash
docker-compose exec backend sudo chown -R frappe:frappe /home/frappe/frappe-bench
```

## File Structure

```
.
├── docker-compose.yml          # Docker Compose configuration
├── Dockerfile                  # Multi-stage Docker build
├── docker-entrypoint.sh        # Container entrypoint script
├── start.sh                    # Startup script
├── reload-doc-watcher.py       # DocType hot reload watcher
├── .env.example                # Environment variables template
├── nginx/
│   └── nginx.conf              # Nginx reverse proxy config
├── config/
│   └── mariadb.cnf             # MariaDB custom configuration
├── apps/                       # Mounted app directories
├── sites/                      # Mounted sites directory
├── logs/                       # Application logs
└── config/                     # Bench configuration
```

## Customization

### Adding New Apps

1. Add app to `APPS_LIST` in `.env`
2. Place app directory in `apps/`
3. Restart services: `docker-compose restart backend`

### Changing Ports

Update port mappings in `.env` and `docker-compose.yml`

### Custom Nginx Configuration

Modify `nginx/nginx.conf` and restart nginx service

## Support

For issues or questions, refer to:
- [Frappe Documentation](https://frappeframework.com/docs)
- [Frappe Bench Documentation](https://github.com/frappe/bench)

