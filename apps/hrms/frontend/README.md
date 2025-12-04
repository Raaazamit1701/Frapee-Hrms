# Frappe HR Frontend

Mobile-first Ionic + Vue 3 PWA for everyday HRMS use cases (attendance, leaves, salary slips, requests, notifications). The app ships inside the HRMS bench as a static asset bundle and talks to the Frappe backend through REST resources and realtime sockets.

## Table of contents

1. [Tech stack](#tech-stack)
2. [Project structure](#project-structure)
3. [Prerequisites](#prerequisites)
4. [Getting started](#getting-started)
5. [Configuration knobs](#configuration-knobs)
6. [Build & deploy](#build--deploy)
7. [Feature overview](#feature-overview)
8. [Data & realtime layer](#data--realtime-layer)
9. [Internationalization](#internationalization)
10. [Troubleshooting](#troubleshooting)

## Tech stack

- **Vue 3 + Vite** for the SPA shell and fast HMR.
- **Ionic Vue** for native-like mobile navigation (`IonApp`, `IonRouterOutlet`, `IonModal`, etc.).
- **Frappe UI** for the resource layer, UI atoms, and Tailwind preset.
- **TailwindCSS** with the Frappe UI preset for theming; safe-area utilities are enabled for iOS/Android PWAs.
- **vite-plugin-pwa** for service worker generation and manifest handling.
- **Firebase Cloud Messaging + relay server** for push notifications.
- **Socket.IO** connected to the bench’s realtime server for live refetch events.

## Project structure

```
apps/hrms/frontend
├── src/
│   ├── App.vue              # Ionic shell + global toasts/install prompts
│   ├── main.js              # App bootstrap, service worker + push setup
│   ├── router/              # Route modules grouped by HR domains
│   ├── data/                # Frappe resource helpers (session, user, leaves…)
│   ├── components/          # Ionic-aware UI components and icons
│   ├── views/               # Route views (dashboards, forms, lists)
│   ├── composables/         # Workflow helpers, realtime hooks
│   ├── utils/               # dayjs wrappers, formatters, Ionic config
│   └── plugins/             # Translations and other Vue plugins
├── public/                  # sw.js, push helper, static assets
├── main.css / theme/        # Global styles and CSS variables
├── vite.config.js           # Dev proxy → running bench, PWA config
├── tailwind.config.js       # Imports Frappe UI preset + content globs
└── package.json
```

## Prerequisites

- Node 18+ (or the version pinned in `.nvmrc` if present) and Yarn 1.x.
- A running Frappe/HRMS bench (same repo) so API calls and socket events resolve.
- `sites/common_site_config.json` available one or more levels above the app directory (Vite dev proxy parses it to pick the backend port).
- For push notifications:
  - Notification Relay app configured on your site.
  - Firebase project credentials available through the relay server.

## Getting started

```bash
cd /Users/apple/hrms_new/apps/hrms/frontend
yarn install

# Start the frappe bench in another terminal
cd /Users/apple/hrms_new && bench start

# Run the frontend with hot reload
yarn dev        # or yarn ionic:serve for LAN testing
```

What happens when you run `yarn dev`:

- Vite serves the app on `http://localhost:8080`.
- The dev server proxies `/app`, `/api`, `/assets`, etc. to the bench port defined in `sites/common_site_config.json`. If the file is missing, it falls back to port 8000.
- Ionic styles, Tailwind, and Frappe UI components hot-reload automatically.

## Configuration knobs

| Area | Where | Notes |
| --- | --- | --- |
| Dev proxy | `vite.config.js#getProxyOptions` | Reads `common_site_config.json` to forward API + websocket traffic to the correct bench. |
| Static output path | `vite.config.js -> build.outDir` | Emits to `../hrms/public/frontend`, which bench collects under `/assets/hrms/frontend`. |
| Router base | `src/router/index.js` | Defaults to `/hrms`; override by setting `VITE_ROUTER_BASE` (e.g. `/desk`) in `.env.local`. |
| Tailwind theme | `tailwind.config.js` | Extends screens for `display-mode: standalone` and adds padding utilities for safe areas. |
| Push notifications | `src/main.js` + `public/frappe-push-notification.js` | Fetches Firebase config from the relay server, registers SW `sw.js`, and exposes enable/disable helpers. |
| SocketIO URL | `src/socket.js` | Builds URL using `window.site_name` and `socketio_port` from `common_site_config.json`. |

Need the dev server under a different path (e.g. `/desk`)? Create `apps/hrms/frontend/.env.local` with `VITE_ROUTER_BASE=/desk` (or export it inline before `yarn dev`). The router automatically picks up the new base, while production keeps using `/hrms` unless you override the variable during `yarn build`. Setting `VITE_ROUTER_BASE=/` in `.env.local` makes the app load at `http://localhost:8080/`.

## Build & deploy

```bash
# build with versioned assets and copy HTML entry into the bench
yarn build
```

Build steps:

1. Vite outputs production assets to `apps/hrms/hrms/public/frontend`.
2. `yarn copy-html-entry` copies the HTML template into `apps/hrms/hrms/www/hrms.html` so bench can serve it at `/hrms`.
3. Run `bench build --app hrms` (or `bench build`) so the assets get fingerprinted and collected under `sites/assets/hrms/frontend`.

CI/CD tips:

- Always run `yarn install --frozen-lockfile` to respect the committed dependency tree.
- Pair `yarn build` with backend migrations (`bench migrate`) so new API endpoints are available for the PWA immediately.

## Feature overview

- **Authentication & session guard**: `src/data/session.js` and `router.beforeEach` redirect unauthenticated users to the Login view and validate the mapped Employee record.
- **Home dashboard**: aggregates attendance status, leave balances, quick actions, announcements.
- **Attendance module**: dashboards, check-ins, shift requests, and assignment workflows under `src/views/attendance`.
- **Leave management**: balances, calendars, requests, approvals (`src/views/leave`).
- **Expense & employee advances**: capture forms, document lists, summary widgets (`src/views/expense_claim` / `employee_advance`).
- **Salary slips**: summary dashboards plus detailed slip viewers.
- **Notifications center**: displays realtime items and interacts with push tokens.
- **Profile & settings**: change language, toggle push notifications, view PWA install prompts.

## Data & realtime layer

- **Resources**: Each entity exposes a `resource` via Frappe UI’s `createResource` or `createListResource`. They live under `src/data/` (e.g., `attendance.js`, `leaves.js`, `user.js`).
- **Global providers**: `main.js` loads session, user, employee resources and injects them via `app.provide("$session", ...)` for easy consumption in components and composables.
- **Realtime refresh**: `src/socket.js` connects to the bench Socket.IO server. Backend events trigger `hrms:refetch_resource`, and cached resources/list resources automatically reload.

```7:32:apps/hrms/frontend/src/socket.js
import { io } from "socket.io-client"
...
socket.on("hrms:refetch_resource", (data) => {
	if (data.cache_key) {
		let resource =
			getCachedResource(data.cache_key) ||
			getCachedListResource(data.cache_key)

		if (resource) {
			resource.reload()
		}
	}
})
```

- **Offline/PWA**: `vite-plugin-pwa` runs in `injectManifest` mode, meaning you can customize `public/sw.js` while still benefiting from Vite’s bundling. Service workers are registered once the router is ready.

## Internationalization

- `src/plugins/translationsPlugin.js` boots before `app.mount`.
- Inside `router.isReady` the app waits for `translationsPlugin.isReady()` so that the initial render already has translated labels.
- Language selection is controlled from the settings/profile views and stored as part of the user/employee preference resource.

## Troubleshooting

- **Blank screen / 404 during `yarn dev`**: Ensure `bench start` is running and `sites/common_site_config.json` is discoverable. The dev proxy traverses upward from the frontend folder until it finds a `sites/` and `apps/` directory.
- **Socket errors**: Confirm `socketio_port` exists in `common_site_config.json` and that `bench start` launched the realtime worker. In production, the PWA uses the fully qualified site hostname.
- **Push notifications not working**: Verify the Notification Relay app is installed/configured; `window.frappe.boot.push_relay_server_url` must be populated for `FrappePushNotification.fetchWebConfig` to succeed.
- **Build outputs not updating in bench**: After `yarn build`, run `bench build --app hrms` (or `bench build`) so the processed assets are copied into `sites/assets`. Make sure `apps/hrms/hrms/public/frontend` is tracked or included during deployment.
- **Tailwind classes missing**: If you add new file locations, extend the `content` array in `tailwind.config.js` so PurgeCSS picks them up.

---

Need more context or diagrams? Ping the frontend team in the HRMS repo discussions with the scenario, and link to this README so it stays current.


