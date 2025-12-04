# Runtime Configuration

The `config/` directory anchors all of the bench-level services you see in the `Procfile`. Use these files to tune ports, memory limits, and worker locks without diving into the apps themselves.

## Redis Services

| File | Purpose | Key Settings |
| --- | --- | --- |
| `redis_cache.conf` | In-memory cache for Desk sessions, metadata, and Socket.IO presence. Writes RDB snapshots to `config/pids`. | `port 6382`, `maxmemory 819mb`, `maxmemory-policy allkeys-lru`, `aclfile config/redis_cache.acl`. |
| `redis_queue.conf` | Background job queue transport read by `bench worker` / `bench schedule`. | `port 6383`, default persistence disabled (pure in-memory), ACL file at `config/redis_queue.acl`. |
| `redis_*.acl` | Optional ACL definitions if you enable Redis auth. Currently empty but kept so Redis can start with ACL support toggled on. |

The PID directory (`config/pids/`) stores Redis pidfiles (`redis_cache.pid`, `redis_queue.pid`) and snapshot data (`redis_queue.rdb`). Supervisors rely on these paths to determine whether a process is already running.

## Locks and Scheduler Metadata

| File | Description |
| --- | --- |
| `bench_build.lock` | Prevents overlapping `bench build` processes. Delete only if a build crashed and left the lock behind. |
| `scheduler_process` | Stores the PID of the active scheduler so `bench schedule` does not spawn duplicates. |
| `site_config.lock` | Guards multi-site operations (install, migrate) from running concurrently. |

## When to Edit

- **Changing ports/hosts**: Update `redis_cache.conf` / `redis_queue.conf`, then restart the affected process (`bench restart --redis-cache` etc.) so workers reconnect.
- **Resetting stuck services**: Remove the corresponding `.pid` and lock files _only after_ confirming the process is no longer running.
- **Security hardening**: Populate the ACL files with `user` directives and enable `use_redis_auth` in `sites/common_site_config.json`.

These configs complement the global site settings found in `sites/common_site_config.json`, which in turn instruct Bench which hostnames and Redis URLs to use at runtime.

