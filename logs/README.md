# Bench Logs

All framework-level logs produced by `bench start` land in this directory. When debugging, start here before diving into per-site logs under `sites/<site>/logs/`.

## Key Files

| File | Source | What to look for |
| --- | --- | --- |
| `bench.log` | `bench start` supervisor | High-level lifecycle messages (services starting, port bindings, tracebacks that bubble up to the orchestrator). |
| `frappe.log` | Python web workers | Request tracebacks, Python exceptions, REST handler errors. |
| `database.log*` | MariaDB client wrapper | Slow query output and SQL errors. The suffix `.1`, `.2`, ... are rotated archives (oldest has the highest number). |
| `scheduler.log` | `bench schedule` | Results of scheduled jobs, including retries or failures of `frappe.enqueue` tasks. |
| `worker.log` / `worker.error.log` | `bench worker` | Background job output (stdout/stderr). Check the `.error` file for tracebacks raised by jobs. |
| `cssutils.log`, `render-template.log` | Asset pipeline | CSS parsing errors or Jinja-render failures triggered during asset compilation. |

## Debugging Tips

- Tail a specific log while reproducing the issue, e.g. `tail -f logs/frappe.log`.
- When a worker crashes repeatedly, inspect both `worker.log` and `worker.error.log` to correlate queue payloads with stack traces.
- Rotate or truncate bloated logs with standard tools (`logrotate`, `> logs/frappe.log`) only when services are stopped to avoid partial lines.

Remember that every site also keeps its own log bundle under `sites/<site>/logs`; use those if the bug is isolated to a single tenant.

