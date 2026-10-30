# Lane Cart Backend

Production-ready Node.js API for Lane Cart Vendors app and Admin panel.

## Setup

```bash
cd Backend
npm install
cp .env.example .env
npm run seed
npm run dev
```

### Database

Uses real MongoDB:

```env
USE_MEMORY_DB=false
MONGODB_URI=mongodb://127.0.0.1:27017/lanecart
```

- Local: install MongoDB and keep the Windows service running on port `27017`.
- Atlas: set `MONGODB_URI=mongodb+srv://.../lanecart?retryWrites=true&w=majority`
- Health check includes DB status: `GET /health`

API: `http://localhost:2000`

Default admin (after seed):
- Email: `admin@lanecart.in`
- Password: `Admin@12345`

## Main endpoints

### Vendor
- `POST /api/auth/login` — `{ identifier, password }`
- `GET /api/auth/me` — Bearer vendor token
- `POST /api/vendors/register` — multipart form (`shopName`, `ownerName`, `mobile`, `category`, `market`, `shopPhoto`)
- `GET /api/vendors/home` — Home screen payload (shop, stats, categories, products)
- `GET /api/vendors/categories`
- `POST /api/vendors/categories` — `{ name }`
- `GET /api/vendors/products?category=`
- `GET /api/vendors/inventory` — inventory list
- `POST /api/vendors/inventory` — add product (`name`, `category`, `price`, ...)
- `PATCH /api/vendors/inventory/:id`
- `DELETE /api/vendors/inventory/:id`
- `GET /api/vendors/profile` — profile + stats + pending `subscriptionRequest` (Profile tab)
- `GET /api/vendors/profile/sales` — monthly sales breakdown
- `PATCH /api/vendors/profile` — update shop details
- `GET /api/vendors/profile/subscription/request` — pending subscription change (QR payment)
- `POST /api/vendors/profile/subscription/request` — `{ subscriptionPlan }` — creates QR + waits for admin approval
- `DELETE /api/vendors/profile/subscription/request` — cancel pending request
- `PATCH /api/vendors/profile/password` — `{ currentPassword, newPassword }`
- `PATCH /api/vendors/profile/photo` — multipart `shopPhoto`
- `DELETE /api/vendors/profile/photo` — remove shop photo

Registration creates a **pending** vendor with login credentials (phone + password). Vendor is auto-logged in and sees a waiting screen until admin approval. Login works for **pending** and **active** vendors (phone number + password).
Adding a product auto-creates the category if it does not exist. Admin vendor list shows `productCount` and `categoryCount`.
On approve, existing registration password is kept (no reset).

### Admin
- `POST /api/admin/login` — `{ email, password }`
- `GET /api/admin/dashboard`
- `GET /api/admin/vendors?status=pending`
- `GET /api/admin/subscriptions?status=pending` — subscription change requests (verify UPI payment)
- `POST /api/admin/subscriptions/:id/approve` — activate vendor plan after payment verified
- `POST /api/admin/subscriptions/:id/reject` — `{ rejectionReason? }`
- `POST /api/admin/vendors/:id/approve`
- `POST /api/admin/vendors/:id/reject`
- `GET /api/admin/vendors/:id/home` — manage vendor Home data
- `PATCH /api/admin/vendors/:id/shop` — `{ shopName, shopTagline }`
- `POST /api/admin/vendors/:id/categories`
- `DELETE /api/admin/vendors/:id/categories/:categoryId`
- `POST /api/admin/vendors/:id/products`
- `PATCH /api/admin/vendors/:id/products/:productId`
- `DELETE /api/admin/vendors/:id/products/:productId`
- `POST /api/admin/vendors/:id/orders` — record order for Home stats
- `GET /api/admin/vendors/:id/profile` — full profile + stats + monthly sales
- `PATCH /api/admin/vendors/:id/profile` — edit vendor profile (syncs to app)
- `PATCH /api/admin/vendors/:id/profile/subscription`
- `PATCH /api/admin/vendors/:id/profile/password` — `{ newPassword }` admin reset
- `PATCH /api/admin/vendors/:id/profile/status` — `{ status: active|suspended }`
- `PATCH /api/admin/vendors/:id/profile/photo` — multipart `shopPhoto`
- `DELETE /api/admin/vendors/:id/profile/photo`

On approve, API returns existing registration credentials (`mobile`, `password`) for the vendor.
