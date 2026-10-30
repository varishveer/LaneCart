# 09 — Configuration, Deployment & Maintenance Guide

> **Focus**: Complete environment configuration dictionary, local startup commands for all 4 services, database seeders, production hardening, and troubleshooting solutions for known pitfalls.

---

## 1. Master Environment Configuration (`Backend/.env`)

All backend services run under a **single unified environment configuration** located at `Backend/.env`. Never create separate `.env` files in nested submodules (`Customers Backend` or `Delivery Backend`).

| Variable | Default Value | Required in Prod | Description & Security Impact |
| :--- | :--- | :--- | :--- |
| `NODE_ENV` | `development` | Yes | Set to `'production'` to enable strict security checks. |
| `PORT` | `9100` | Yes | HTTP listening port for the unified Express server. |
| `USE_MEMORY_DB` | `false` | Blocked in Prod | If `true`, runs in-memory MongoDB. Prohibited in production. |
| `MONGODB_URI` | `mongodb://127.0.0.1:27017/locolo` | Yes | MongoDB connection string (local or MongoDB Atlas). |
| `JWT_SECRET` | *(64-char random hex)* | Yes | Cryptographic secret for signing Vendor JWT tokens. |
| `JWT_EXPIRES_IN` | `7d` | No | Vendor session token lifespan. |
| `ADMIN_JWT_SECRET` | *(64-char random hex)* | Yes | Cryptographic secret for signing Admin JWT tokens. |
| `ADMIN_JWT_EXPIRES_IN`| `1d` | No | Admin session token lifespan. |
| `RIDER_JWT_SECRET` | *(64-char random hex)* | Yes | Cryptographic secret for Delivery Rider JWT tokens. |
| `RIDER_JWT_EXPIRES_IN`| `30d` | No | Delivery partner session token lifespan. |
| `CORS_ORIGINS` | `http://localhost:3000` | Yes | Comma-separated list of allowed origins for web admin. |
| `UPLOAD_DIR` | `uploads` | No | Relative or absolute path for file storage. |
| `MAX_FILE_SIZE_MB` | `5` | No | Maximum allowed image file size in megabytes. |
| `SEED_ADMIN_EMAIL` | `admin@lanecart.in` | Yes | Default administrator email seeded on first boot. |
| `SEED_ADMIN_PASSWORD`| `Admin@12345` | Yes | Default administrator password seeded on first boot. |
| `SEED_ADMIN_NAME` | `Lane Cart Admin` | No | Admin profile display name. |
| `LANE_CART_UPI_ID` | `uzaifrocks27-1@oksbi` | Yes | Primary platform UPI ID for subscriptions & payments. |
| `LANE_CART_UPI_PAYEE_NAME`| `UZAIF Khan` | Yes | Official merchant payee name displayed in UPI apps. |
| `ADMIN_PASSWORD_REVEAL_CODE`| `1111` | Yes | Security PIN required to reveal vendor passwords. |
| `PASSWORD_REVEAL_KEY`| *(64-char random key)* | Yes | AES-256-GCM symmetric key encrypting vendor passwords. |
| `DEFAULT_RIDER_EARNING`| `40` | No | Standard delivery partner payout per completed order (₹). |

---

## 2. Local Development Setup & Commands

### 2.1 Prerequisites
- **Node.js**: v18.x or v20.x LTS
- **MongoDB**: v6.x or v7.x running locally on port 27017 (or MongoDB Atlas URI)
- **Flutter SDK**: 3.x+ and Dart 3.x
- **Package Managers**: `npm` (Node) and `flutter` (Dart)

### 2.2 Starting the Unified Backend API (Port 9100)
```bash
cd "Backend"
npm install
npm run dev
# Server will start on http://localhost:9100
# Health check available at http://localhost:9100/health
```

### 2.3 Starting the Next.js Admin Web Panel (Port 3000)
```bash
cd "admin"
npm install
npm run dev
# Admin dashboard will start on http://localhost:3000
# Log in with: admin@lanecart.in / Admin@12345
```

### 2.4 Running the Flutter Mobile Apps
For each mobile app, ensure your emulator or physical Android/iOS device is connected:

#### 1. Customer App (`locolo_customers`):
```bash
cd "locolo_customers"
flutter pub get
flutter run -d chrome # or -d android
```

#### 2. Vendor App (`locolo_vendors`):
```bash
cd "locolo_vendors"
flutter pub get
flutter run -d chrome # or -d android
```

#### 3. Delivery Partner App (`locolo_delivery`):
```bash
cd "locolo_delivery"
flutter pub get
flutter run -d chrome # or -d android
```

---

## 3. Database Seeding & Verification Utilities

The repository includes pre-built utility scripts in `Backend/src/` to initialize and verify system state:

### 3.1 Automated Startup Seeders
Executed automatically every time `Backend/src/server.js` boots:
- **`ensureAdmin()`**: Creates the default admin account if none exists.
- **`migrateLoginPasswords()`**: Encrypts any unencrypted legacy vendor passwords into AES-256-GCM vault fields.
- **`seedDefaultCategories()`**: Seeds default catalog categories (Chikan & Embroidery, Jewelry, Decorative, etc.).
- **`seedDefaultMarkets()`**: Seeds Lucknow heritage markets (Aminabad, Chowk, Hazratganj).

### 3.2 Manual Test Seeders & Flow Verifiers
Run directly from terminal inside `Backend/`:
- **Seed 3 Dummy Vendors with Products**:
  ```bash
  node src/seed_3_dummy_vendors.js
  ```
- **Verify Complete Order & Fulfillment Flow**:
  ```bash
  node src/test_flow_verification.js
  ```
- **Verify Customer App Cart & Search Synchronization**:
  ```bash
  node src/test_customer_app_sync.js
  ```
- **Verify Verified Purchase Reviews**:
  ```bash
  node src/test_review_verification.js
  ```

---

## 4. Production Deployment & Hardening

### 4.1 Process Management (PM2)
In production, manage the Node.js API with PM2 to ensure auto-restart on crashes or system reboots:
```bash
npm install -g pm2
cd "Backend"
pm2 start src/server.js --name "lanecart-api" --time
pm2 save
pm2 startup
```

### 4.2 Nginx Reverse Proxy Configuration
Recommended Nginx virtual host configuration:
```nginx
server {
    server_name api.lanecart.in;

    # Media uploads with long caching
    location /uploads/ {
        alias /var/www/lanecart/Backend/uploads/;
        expires 7d;
        add_header Cache-Control "public, no-transform";
    }

    # API endpoints proxy
    location / {
        proxy_pass http://127.0.0.1:9100;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        client_max_body_size 10M;
    }
}
```

---

## 5. Known Gotchas & Troubleshooting Playbook

### 5.1 Issue: `Cannot overwrite model once compiled`
- **Cause**: Nested packages (`Customers Backend` or `Delivery Backend`) having their own copy of Mongoose resolving separate singletons.
- **Solution**: Handled automatically in `Backend/src/server.js` via the dynamic module hook (`patchedLoad`). If adding a new subpackage, ensure it does not bypass the host module resolver.

### 5.2 Issue: `Port 9100 is already in use (EADDRINUSE)`
- **Cause**: A previous Node process was terminated uncleanly.
- **Fix (Windows Powershell)**:
  ```powershell
  Get-Process -Id (Get-NetTCPConnection -LocalPort 9100).OwningProcess | Stop-Process -Force
  ```
- **Fix (Linux / macOS)**:
  ```bash
  kill -9 $(lsof -t -i:9100)
  ```

### 5.3 Issue: `Missing RIDER_JWT_SECRET`
- **Cause**: Starting the server without `RIDER_JWT_SECRET` defined in `Backend/.env`.
- **Fix**: Open `Backend/.env` and verify `RIDER_JWT_SECRET` is populated with a strong secret key.

### 5.4 Issue: Images Return 404 in Flutter App
- **Cause**: Uploads folder path mismatch or running the server from an unexpected working directory.
- **Verification**: `Backend/src/server.js` automatically mounts both `Backend/uploads` and root `uploads/`. Ensure uploaded images exist on disk in `Backend/uploads/products/` or `Backend/uploads/delivery-proofs/`.
- **Media Base URL**: In physical Android test devices, `localhost` refers to the phone itself. Set `ApiConfig.baseUrl` to your machine's LAN IP (e.g. `http://192.168.1.50:9100`).
