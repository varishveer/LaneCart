# 07 — Admin Operations & Platform Playbook

> **Focus**: Platform control center architecture, Next.js 14 management portal, daily operational workflows, vendor and rider moderation, manual order dispatch, subscription bank reconciliation, platform fee configurations, and support resolutions.

---

## 1. Admin System Architecture

The Lane Cart Admin Portal is a Next.js 14 web application located in `admin/` running on `http://localhost:3000`. It connects to the unified Express API (`http://localhost:9100/api/admin/*`) via Bearer JWT tokens signed with `ADMIN_JWT_SECRET`.

```
admin/app/
├── (Auth & Control)
│   ├── login/                  → Admin credential entry
│   ├── dashboard/              → Real-time operational KPI counters
│   └── ops-playbook/           → Interactive operations guidance
├── (Vendor Operations)
│   ├── vendors/                → Vendor list, status filters, approvals
│   │   └── [id]/               → Deep profile, AES password reveal, catalog editor
│   └── subscriptions/          → UPI subscription verification board
├── (Order Fulfillment)
│   ├── cart-orders/            → Unified customer order fulfillment
│   ├── delivery-orders/        → Rider assignment & open offer dispatch
│   └── enquiry-orders/         → Special order dispatches from customer enquiries
├── (Fleet & Delivery)
│   ├── riders/                 → Fleet KYC, approvals, suspensions, settlements
│   └── delivery-earnings/      → Cash collections vs earnings ledger
├── (Catalog & Pricing)
│   ├── categories/             → Global category taxonomy
│   ├── markets/                → Lucknow heritage market hubs
│   ├── checkout-charges/       → Dynamic platform fees and delivery surcharges
│   └── coupons/                → Promotional discount vouchers
└── (Customer Care)
    ├── returns/                → 30-minute return request adjudication
    ├── reviews/                → Verified review moderation
    ├── support/                → Customer helpdesk tickets
    ├── enquiries/              → "Find for Me" product hunt requests
    └── password-resets/        → Account credential recovery
```

---

## 2. Admin Authentication & Session Security

### 2.1 Default Bootstrap Credentials
When the unified API starts (`Backend/src/server.js`), `ensureAdmin()` checks if an admin user exists. If not, it seeds:
- **Email**: `admin@lanecart.in` (configurable via `SEED_ADMIN_EMAIL`)
- **Password**: `Admin@12345` (configurable via `SEED_ADMIN_PASSWORD`)
- **Role**: `'admin'`

### 2.2 Token Persistence & Legacy Migration
In `admin/lib/api.js`:
- Active tokens are stored in `localStorage` under `lane_cart_admin_token` and `lane_cart_admin_user`.
- Automatically migrates legacy keys `locolo_admin_token` and `locolo_admin_user` on initial load.
- Admin tokens expire after 24 hours (`ADMIN_JWT_EXPIRES_IN=1d`).

### 2.3 Real-Time Auto-Refresh
High-velocity pages (such as `cart-orders`, `delivery-orders`, and `returns`) include background polling via `adminAutoRefresh.js` to ensure dispatchers see incoming orders without manual browser refreshes.

---

## 3. Vendor Review & Password Reveal Playbook

### 3.1 Vetting New Vendor Applications
1. Navigate to **Vendors** (`/vendors`). Filter by **Pending**.
2. Click on a vendor row to open `/vendors/[id]`.
3. Inspect:
   - Storefront photo (`shopPhotoUrl`).
   - Shop name and heritage market assignment (e.g. *Royal Chikan, Aminabad*).
   - Primary category and phone number.
4. **Approve**: Sets `vendor.status = 'active'`, allowing vendor to log in and receive orders.
5. **Reject**: Requires inputting a clear rejection reason displayed to the vendor.

### 3.2 Secure Password Reveal Operation
If a vendor forgets their password and calls the helpdesk:
1. Open the vendor's profile page in the admin portal.
2. Click the **Reveal Password** button beside the masked password field.
3. A security modal prompts for the **Admin Security PIN**.
4. Enter `1111` (or the configured `ADMIN_PASSWORD_REVEAL_CODE`).
5. Next.js calls `POST /api/admin/vendors/:id/profile/reveal-password`.
6. The backend decrypts the AES-256-GCM ciphertext from `vendor.loginPassword` using `PASSWORD_REVEAL_KEY` and displays the exact plaintext password.

### 3.3 Overriding Monetization Constraints
In the vendor profile editor:
- **Force Free Mode (`billingModeForcedFree`)**: Toggle on to permanently exempt a heritage vendor from the 10-unit subscription rule.
- **Bypass 10-Unit Rule (`subscriptionUnlockBypassed`)**: Toggle on to allow a vendor to purchase a Standard or Gold plan before selling 10 units.

---

## 4. Subscription Bank Reconciliation Playbook

When a vendor sells 10+ units and purchases a plan:
1. Navigate to **Subscriptions** (`/subscriptions`).
2. The board lists pending `SubscriptionChangeRequest` records.
3. Each record shows:
   - Vendor Shop Name & Shop ID.
   - Selected Plan: `Basic (₹149)`, `Standard (₹249)`, or `Gold (₹349)`.
   - Vendor submitted **12-Digit UTR Number**.
   - Timestamp of submission.
4. **Reconciliation Steps**:
   - Open company bank statement or SBI UPI merchant dashboard (`uzaifrocks27-1@oksbi`).
   - Search for the 12-digit UTR.
   - Verify the credited amount matches the plan price.
5. **Approve**:
   - Calls `POST /api/admin/subscriptions/:id/approve`.
   - Automatically computes 30-day expiry in IST.
   - Sets `vendor.subscriptionActive = true` and unlocks catalog limits.
   - Shop status immediately switches to **Online**.

---

## 5. Order Dispatch & Delivery Fleet Playbook

### 5.1 Supervising Customer Orders
Navigate to **Cart Orders** (`/cart-orders`):
- Displays all customer orders with status chips: `placed`, `confirming`, `out_for_delivery`, `delivered`, `cancelled`.
- If an order has been `placed` for > 15 minutes and the vendor hasn't acknowledged it:
  - Admin can click **Send to Vendor Notification** (`POST /api/admin/cart-orders/:id/send-to-vendor`).
  - Or manually advance status to `confirming` on behalf of the vendor.

### 5.2 Delivery Fleet Operations (`/delivery-orders` & `/riders`)
- **Manual Rider Assignment**:
  - If no rider accepts an open broadcast, admin selects a specific rider from the dropdown and clicks **Assign** (`POST /api/admin/delivery-orders/:id/assign`).
- **Unassign Rider**:
  - If an assigned rider has vehicle breakdown, admin clicks **Unassign** (`POST /api/admin/delivery-orders/:id/unassign`). Order is returned to the open broadcast pool.
- **Manual Open Offer**:
  - To push an urgent order into the open broadcast pool before the vendor finishes packing, admin clicks **Broadcast Offer** (`POST /api/admin/delivery-orders/:id/open-offer`).

### 5.3 Rider Cash Collections & Settlement Ledger (`/delivery-earnings`)
- Displays real-time ledger for each delivery partner:
  - Total deliveries completed.
  - Total rider earnings accrued (₹40 per order).
  - Total Cash collected at customer doors (COD).
  - Net balance owed to or from the rider.
- **Recording Cash Clearance**:
  - When a rider visits the office to submit collected cash, admin clicks **Record Settlement** (`POST /api/admin/riders/:id/settlements`).
  - Records cash receipt, notes, and resets outstanding COD balance.

---

## 6. Return & Exchange Adjudication Playbook

When a customer submits a return within 30 minutes of delivery:
1. Navigate to **Returns** (`/returns`).
2. Inspect customer report:
   - Order number and delivery timestamp.
   - Photo proof of damage uploaded by customer.
   - Customer reason and comments.
3. **If Valid Damage**:
   - Click **Approve**.
   - Request moves to vendor action queue (`approved`).
   - Vendor is notified to either refund or exchange.
4. **Monitoring Refund Resolution**:
   - When vendor selects "Return", they pay Lane Cart UPI and submit their UTR.
   - Admin verifies payment and triggers customer refund.
5. **Monitoring Exchange Resolution**:
   - Vendor confirms receipt of old item and sends replacement.
   - Rider delivers replacement.
   - Admin marks exchange terminal status as `exchanged`.

---

## 7. Platform Configurations & Catalog Taxonomy

### 7.1 Managing Lucknow Heritage Markets (`/markets`)
- Admin can add, reorder, or toggle active status of market hubs:
  - `Aminabad`, `Chowk`, `Hazratganj`, `Nakhas`, `Alambagh`, etc.
- Changes propagate immediately to all customer and vendor app dropdowns.

### 7.2 Managing Product Categories (`/categories`)
- Admin creates categories with Lucide icons (e.g. `shirt`, `watch`, `gift`, `sparkles`).
- Configures sort order and active status.

### 7.3 Platform Fees & Delivery Pricing (`/checkout-charges`)
- Configurable fee types:
  - `platform_fee`: Fixed platform convenience fee (e.g. ₹5 or ₹10).
  - `delivery_charge`: Flat or tiered delivery fee charged to customer.
- Allows enabling or disabling charges with effective date ranges.

### 7.4 Promotional Coupons (`/coupons`)
- Create discount codes for marketing campaigns (e.g. `LUCKNOWFIRST`, `FESTIVE10`):
  - `discountType`: `'percentage'` or `'flat'`.
  - `discountValue`: e.g. 10% or ₹100.
  - `maxDiscount`: Ceiling cap on percentage discounts.
  - `minCartValue`: Minimum order value required to apply.
  - `expiresAt`: Coupon expiry date.
