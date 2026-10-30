# 01 — System Architecture & Technology Stack

> **Focus**: System structure, runtime environment, server unification pattern, dependency management, media handling, and client application architectures.

---

## 1. High-Level Architecture

Lane Cart operates as a **unified monolith API** with three distinct client mobile apps and one web admin dashboard.

```
                           +------------------------+
                           |  Next.js 14 Web Panel  |
                           |       (Port 3000)      |
                           +-----------+------------+
                                       |
+----------------------+               | Bearer JWT (/api/admin/*)
| Flutter Customer App |               |
|  (locolo_customers)  +----+          |
+----------------------+    |          |
                            |          v
+----------------------+    |   +------------------------------------+
|  Flutter Vendor App  +----+-->| Unified Express.js API (Port 9100)  |
|   (locolo_vendors)   | REST   |   - Intercepted Mongoose Loader    |
+----------------------+    |   |   - Centralized JWT & Uploads      |
                            |   +-----------------+------------------+
+----------------------+    |                     |
| Flutter Delivery App +----+                     v
|  (locolo_delivery)   |            +----------------------------+
+----------------------+            |  MongoDB Database: locolo  |
                                    | (27 Active Models / Collections) |
                                    +----------------------------+
```

---

## 2. The Unified Node.js API Architecture

### 2.1 The Multi-Package Mongoose Resolution Patch
In the codebase, `Backend/` contains two historically nested subprojects:
- `Backend/Customers Backend/`
- `Backend/Delivery Backend/`

Both subpackages maintain their own `package.json` and `node_modules` folders containing Mongoose. If loaded natively, Node would resolve different Mongoose singletons, causing schema conflicts (e.g., `Cannot overwrite model once compiled` or cross-schema population failures).

To solve this cleanly, `Backend/src/server.js` implements a dynamic module loader hook at lines 16–23:

```javascript
const hostMongooseResolved = require.resolve('mongoose');
const originalLoad = Module._load;
Module._load = function patchedLoad(request, parent, isMain) {
  if (request === 'mongoose') {
    return originalLoad.call(this, hostMongooseResolved, parent, isMain);
  }
  return originalLoad.call(this, request, parent, isMain);
};
```
**Key Rule for AI**: All models across the entire backend share a **single Mongoose instance** connected to the same database.

### 2.2 Shared Schema Registration Order
Models are pre-registered in `server.js` before routes are mounted, ensuring the richest shared schemas take precedence:
1. `Coupon.js` (from Customers Backend)
2. `CartOrder.js` (from Customers Backend)
3. `Product.js` (from Customers Backend)
4. `Enquiry.js`, `PriceRequest.js`, `ReturnRequest.js`, `SupportMessage.js`, `PasswordResetRequest.js`
5. `Rider.js` (from Delivery Backend)
6. `Vendor.js`, `Admin.js`, `ProductCategory.js` (from Backend/src/models)

### 2.3 Single Port & Route Routing Table
The entire backend runs on **port 9100** (configured via `PORT=9100` in `Backend/.env`).

```
HTTP Port :9100
├── /health                                 → Health check with DB connection state
├── /legal, /privacy, /terms                → Static HTML legal pages
├── /uploads/*                              → Static file upload storage
├── /api/categories                         → Public active categories list
├── /api/markets                            → Public active Lucknow markets list
├── /api/customers/*                        → Customer app API endpoints
├── /api/riders/*                           → Delivery rider API endpoints
├── /api/auth/*                             → Vendor authentication endpoints
├── /api/vendors/*                          → Vendor shop & catalog endpoints
├── /api/coupons/*                          → Coupon lookup & validation endpoints
└── /api/admin/*                            → Unified Admin control panel endpoints
    ├── (1) Delivery Admin Routes           → Riders, Delivery Orders, Settlements
    ├── (2) Customers Admin Routes          → Cart Orders, Charges, Returns, Wishlists
    └── (3) Vendor Admin Routes             → Vendors, Approvals, Catalog, Subscriptions
```

> **Route Precedence Note**: In Express, `/api/admin` has multiple routers mounted sequentially (`deliveryAdminRoutes`, `customersAdminRoutes`, `vendorAdminRoutes`). More specific routes (e.g. `/api/admin/riders`, `/api/admin/cart-orders`) take precedence before catch-all vendor admin routes.

---

## 3. Technology Stack Breakdown

### 3.1 Backend Service
- **Runtime**: Node.js (v18+)
- **Framework**: Express.js 4.x
- **Database**: MongoDB (v6.x or v7.x), queried via **Mongoose 8.x**
- **Authentication**:
  - Vendors: `JWT_SECRET`, tokens valid for 7 days (`JWT_EXPIRES_IN=7d`), `bcryptjs` password hashing.
  - Delivery Riders: `RIDER_JWT_SECRET`, tokens valid for 30 days (`RIDER_JWT_EXPIRES_IN=30d`).
  - Admins: `ADMIN_JWT_SECRET`, tokens valid for 1 day (`ADMIN_JWT_EXPIRES_IN=1d`).
  - Customers: Device ID based guest session, with optional mobile password auth (`CustomerAccount`).
- **Security & Protection**:
  - `helmet` with `contentSecurityPolicy: false` and permissive cross-origin resource policy.
  - `cors` accepting all incoming origins dynamically (`return callback(null, true)`) to prevent CORS errors during preview/LAN access.
  - `express-rate-limit`: Auth endpoints limited to 200 req/15min in dev (30 in prod); General API limited to 5000 req/15min in dev (600 in prod).
  - Encrypted Password Vault: AES-256-GCM symmetric encryption for vendor login passwords using `PASSWORD_REVEAL_KEY`.

### 3.2 Admin Control Panel (`admin/`)
- **Framework**: Next.js 14 (App Router)
- **UI Library**: React 18, Tailwind CSS, Lucide React icons
- **State & Networking**:
  - Pure native `fetch` abstractions (`admin/lib/api.js`).
  - LocalStorage token persistence (`lane_cart_admin_token`, `lane_cart_admin_user`).
  - Automatic legacy storage migration from `locolo_admin_*` keys to `lane_cart_admin_*`.
  - Auto-refresh mechanisms (`adminAutoRefresh.js`) for orders and requests boards.

### 3.3 Flutter Mobile Applications

#### 1. Customer App (`locolo_customers`)
- **SDK**: Flutter 3.x, Dart 3.x
- **State Management**: Reactive singleton stores using `ChangeNotifier` and `ListenableBuilder`:
  - `CartStore`, `WishlistStore`, `EnquiryStore`, `EnquiryOrderStore`, `LocalOrderStore`, `ProfileStore`, `AddressStore`, `PriceRequestStore`, `RecentViewStore`.
- **Identity**: Persistent `deviceId` generated via `uuid` and stored in `SharedPreferences`.
- **Theme**: Warm Lucknow heritage palette (Burgundy, Gold accents, Cream surfaces).
- **Localization**: `LocaleController` supporting English and Hindi (Devanagari).

#### 2. Vendor App (`locolo_vendors`)
- **SDK**: Flutter 3.x, Dart 3.x
- **State Management**: Scoped providers and controllers.
- **Key Modules**:
  - Catalog photo upload with Multer multipart encoding.
  - Sizing quantity matrix editor (S, M, L, XL with individual stock counters).
  - Subscription status tracker with live IST date calculation.

#### 3. Delivery App (`locolo_delivery`)
- **SDK**: Flutter 3.x, Dart 3.x
- **State Management**: `PartnerProfileStore` and order action streams.
- **Hardware Integration**:
  - `image_picker` for camera-captured proof of delivery and payment screenshots.
  - `geolocator` for latitude/longitude coordinate stamping upon delivery.

---

## 4. Media Storage & Upload Pipeline

### 4.1 Storage Directories
All media is stored locally in the file system under `Backend/uploads/`:
- `Backend/uploads/` — Shop storefront photos, vendor UPI QR codes, customer enquiry photos.
- `Backend/uploads/products/` — Vendor product catalog photos (up to 4 per product).
- `Backend/uploads/delivery-proofs/` — Photos taken by riders at customer doors.
- `Backend/uploads/payment-proofs/` — Screenshots of online UPI payments verified at the door.

### 4.2 File Validation Rules
- **Maximum File Size**: 5 MB per image (enforced in Multer middleware via `MAX_FILE_SIZE_MB=5`).
- **Allowed Formats**: `.jpg`, `.jpeg`, `.png`, `.webp`.
- **Product Photos Limit**: Maximum 4 images per product (`LIMIT_UNEXPECTED_FILE` handler).

### 4.3 Static URL Resolution
Express serves static files via:
```javascript
app.use('/uploads', express.static(uploadRoot));
```
In the frontend apps, media paths stored as `/uploads/filename.jpg` are converted to absolute URLs via:
- Admin panel: `resolveMediaUrl(path)` prepends `http://localhost:9100` (or `NEXT_PUBLIC_API_URL`).
- Flutter apps: `ApiConfig.resolveMediaUrl(path)` prepends the active backend base URL.
