# KukuTrack

Poultry farm management for East African farmers — track flocks, feed, eggs, mortality, health, inventory, sales, and team members across a mobile app and a web portal backed by one shared API.

## Structure

```
backend/   Node.js + Express + SQLite REST API
mobile/    Flutter app (offline-first, syncs to the backend)
web/       React + TypeScript web portal (Vite)
```

## Features

- **Flock management** — batches, bird counts, house assignment
- **Daily operations** — feed logs, egg collections, mortality records, weight sampling
- **Health** — vaccination scheduling and administration tracking
- **Inventory** — stock levels, cost tracking, low-stock thresholds
- **Sales** — cash and credit sales, payment tracking
- **Team** — multi-farm, per-farm roles (owner/manager/worker)
- **Reports** — profit & loss, revenue/expense breakdowns
- **Smart alerts** — automatic detection of low stock, overdue vaccinations, and overdue credit payments
- **Predictive analytics** — mortality-rate anomaly detection, feed depletion projections, and weight-deviation flags, all computed from each flock's own historical baseline
- **AI assistant** — a chat assistant (web portal) that can answer questions about farm data and create records on request, with every write action requiring explicit user confirmation before it touches the database

## Getting started

### Backend

```
cd backend
npm install
cp .env.example .env   # fill in JWT_SECRET and, if using the AI assistant, ANTHROPIC_API_KEY
npm run dev
```

Runs on `http://localhost:5000` by default (`PORT` in `.env`).

### Web portal

```
cd web
npm install
npm run dev
```

Runs on `http://localhost:5173`. Set `VITE_API_BASE_URL` in `web/.env` if the backend isn't on `http://localhost:5000/api`.

### Mobile

```
cd mobile
flutter pub get
flutter run
```

Update `apiBaseUrl` in `mobile/lib/core/network/api_client.dart` to point at your backend (a LAN IP for a physical device, `10.0.2.2` for the Android emulator).

## Tech stack

- **Backend:** Express 5, better-sqlite3, JWT auth, `@anthropic-ai/sdk`
- **Mobile:** Flutter, Riverpod, sqflite (local-first with pull-based REST sync)
- **Web:** React 19, TypeScript, Vite, react-router
