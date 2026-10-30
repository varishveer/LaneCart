# Lane Cart — Customers Backend

Production Node.js API for the **customer mobile app**. Shares the same MongoDB as the vendor/admin backend so products approved and managed in Admin appear on the customer home screen.

## Ports

| Service | Port |
|---------|------|
| Vendor / Admin API | `2000` |
| **Customers API (this)** | `2100` |
| Admin panel (Next.js) | `3000` |

## Quick start

```bash
cd "Backend/Customers Backend"
npm install
npm run dev
```

Health check: `GET http://127.0.0.1:2100/health`

## Public customer routes

- `GET /api/customers/products?market=Aminabad`
- `GET /api/customers/shops?market=Aminabad`

## Admin routes (same JWT as vendor Backend)

Requires `Authorization: Bearer <admin token>` from the main admin login.

- `GET /api/admin/marketplace?market=Aminabad` — live customer-visible shops + products overview

## Env

Copy `.env.example` → `.env`.

- `MONGODB_URI` — **must match** vendor Backend DB
- `ADMIN_JWT_SECRET` — **must match** vendor Backend
- `UPLOAD_DIR` — defaults to `../uploads` (shared vendor photos)
