# Applications Layer

The `apps/` directory houses every Frappe app that gets mounted into this bench. Each app brings its own Python modules, DocTypes, web assets, and background job handlers. Together they form the full HRMS experience.

## App Breakdown

| App | Path | Role |
| --- | --- | --- |
| **Frappe Framework** | `apps/frappe` | Core framework: HTTP routing, ORM, Desk UI scaffolding, REST, realtime, background jobs, and build tooling. |
| **ERPNext** | `apps/erpnext` | Business logic (Accounting, CRM, Manufacturing, etc.) that HRMS integrates with for ledgers, payroll postings, and shared DocTypes. |
| **HRMS** | `apps/hrms` | Domain-specific HR features (attendance, payroll, onboarding) that sit on top of Frappe + ERPNext primitives. Includes Docker helper files under `apps/hrms/docker/`. |

Every app follows the same structure:

- `app_name/app_name/doctype/**`: DocType definitions and controllers (Python + JSON schema + JS form scripts).
- `app_name/app_name/api.py` & `hooks.py`: Server APIs, scheduled jobs, fixtures, overrides.
- `app_name/app_name/public/` and `.../www/`: Frontend assets (Desk components, portal pages, service workers) compiled by `bench build` into `sites/assets`.
- `app_name/patches/`: Database/data migrations applied during upgrades.
- `app_name/tests/`: Python unit and integration tests.

## Frontend Flow

1. Source files (JS, Vue, SCSS) inside each app's `public` or `www` folders reference components from Frappe UI (`apps/frappe/frappe/public/js`, `apps/hrms/hrms/public/js`).
2. `bench watch` / `bench build` resolves dependencies from `node_modules/` and writes bundles to `sites/assets/<app>/dist`.
3. The Desk shell defined in `apps/frappe/frappe/public/js/desk.js` bootstraps the SPA, loads translations from `sites/assets/locale`, and connects to Socket.IO.

When creating new UI modules, place them beside the feature they belong to (for example `apps/hrms/hrms/public/js/payroll/`), import shared utilities from `frappe/public/js/frappe/ui`, then run `bench watch` for live reloads.

## Backend Flow

1. Incoming requests hit the whitelisted Python methods declared in each app's `hooks.py` or DocType controller.
2. Business logic often composes ERPNext services (`apps/erpnext/...`) for ledger postings or HRMS-specific services (`apps/hrms/hrms/payroll/**`).
3. Long-running tasks enqueue via `frappe.enqueue` so they run inside the workers defined in the root `Procfile`.

Tip: Search for an HRMS feature by DocType—each DocType folder bundles schema, controller, client script, list and form views, so you can trace behaviour end-to-end without hunting through unrelated modules.

## Extending the Apps

- **Add a dependency**: Update the appropriate `requirements.txt` or `package.json` inside the app, then run `bench pip install -r` / `yarn`.
- **Create a site hook**: Edit the app's `hooks.py` to plug into boot sessions, scheduler events, or fixtures.
- **Ship database changes**: Generate a patch (`bench make-patch`) so deploys stay deterministic.

For Docker-based development, reuse the helper compose stack in `apps/hrms/docker` (see details in the root README). It provisions MariaDB, Redis, and a bench container automatically.

