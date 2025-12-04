# HRMS Bench Workspace

This repository is a local Frappe bench that combines the `frappe`, `erpnext`, and `hrms` apps into a single developer workspace. The bench wraps every layer of the stack—from the Desk frontend bundles to the background workers that talk to Redis and MariaDB—so you can trace how HRMS features flow end‑to‑end.

## Stack at a Glance

- **Frontend**: Frappe Desk and portal pages compiled from the assets in each app (`apps/*/public`, `apps/*/www`) and emitted into `sites/assets`. Vue-based Frappe UI components and legacy desk JavaScript live under `apps/frappe` and `apps/hrms`.
- **Backend**: Python services provided by the Frappe Framework inside `apps/frappe`, augmented by ERPNext domain logic (`apps/erpnext`) and HRMS features (`apps/hrms`). Requests hit the WSGI app started through `bench serve`.
- **Database**: Per-site MariaDB schemas configured via `sites/<site>/site_config.json`. Database credentials never leave those files, so new sites can override them safely.
- **Caching, Queues, Realtime**: Redis instances defined in `config/redis_*.conf` (cache, queue, socket.io). Workers (`bench worker`, `bench schedule`) and Socket.IO use those endpoints.
- **Build & Tooling**: Python virtualenv under `env/`, JS dependencies in `node_modules/`, and the Yarn build that writes bundles into `sites/assets`.

## Request and Job Flow

1. **HTTP**: Nginx (or `bench serve` in dev) forwards traffic to the Frappe Python app. Controllers defined in `apps/frappe` or `apps/hrms` render desk pages or REST responses.
2. **Frontend assets**: Desk SPA code is pre-built into `sites/assets/frappe/dist` and `sites/assets/hrms/dist`. On page load, desk makes REST/WebSocket requests back to the Python layer.
3. **Database**: ORM calls translate into SQL issued against the MariaDB schema that matches the active site.
4. **Background jobs**: Long-running or scheduled tasks enqueue in Redis Queue (`redis_queue` process) and are executed by `bench worker` / `bench schedule`.
5. **Realtime updates**: Socket events go through `socketio` (Node + Redis) so Desk widgets can live-update.

## Primary Services

The `Procfile` enumerates everything you typically run via `bench start`:

```
redis_cache: redis-server config/redis_cache.conf
redis_queue: redis-server config/redis_queue.conf
web: bench serve --port 8003
socketio: /usr/local/bin/node apps/frappe/socketio.js
watch: bench watch
schedule: bench schedule
worker: OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES NO_PROXY=* bench worker ...
```

Redis locations, socket ports, and default site bindings live in `sites/common_site_config.json`. Each key (cache, queue, socketio, webserver) maps to the ports the bench will bind locally.

## Development Workflow

1. **Activate Python env**: `source env/bin/activate`.
2. **Install JS deps**: `yarn` (only when package.json changes).
3. **Start bench**: `bench start` (spawns all processes from the Procfile).
4. **Use a site**: `bench use hrms.local` to target the site configured in `sites/hrms.local`.
5. **Build assets**: `bench build` or `bench watch` for live rebuilds.

## Directory Guide

Each top-level folder now has its own README with deeper detail:

| Folder | Purpose |
| --- | --- |
| [`apps/README.md`](apps/README.md) | Application layer (Frappe, ERPNext, HRMS) and how frontend/backends are laid out. |
| [`config/README.md`](config/README.md) | Runtime configuration for Redis, locks, and scheduler metadata. |
| [`sites/README.md`](sites/README.md) | Multi-site structure, assets, and per-site config files. |
| [`logs/README.md`](logs/README.md) | Bench log types and where to look for failures. |
| [`env/README.md`](env/README.md) | Python virtual environment usage guidelines. |
| [`node_modules/README.md`](node_modules/README.md) | JS dependency cache and rebuild instructions. |

Refer to those files whenever you need to trace a feature through the stack.

