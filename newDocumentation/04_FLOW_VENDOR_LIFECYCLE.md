# 04 — Vendor Lifecycle, Catalog & Monetization Flow

> **Focus**: End-to-end shopkeeper journey: registration, encrypted password vault, admin vetting, catalog & sizing matrix, the 10-unit sales unlock threshold, subscription tiers, UPI QR verification, order fulfillment, and return resolutions.

---

## 1. High-Level Vendor Flow Overview

```mermaid
flowchart TD
    Reg[1. Shopkeeper Registers\nlocolo_vendors /api/vendors/register] --> Pending[Status: pending\nEncrypted AES Password Stored]
    Pending --> AdminReview{2. Admin Reviews Shop\nadmin /vendors}
    AdminReview -->|Reject| Rejected[Status: rejected\nReason Recorded]
    AdminReview -->|Approve| ActiveFree[3. Status: active\nBilling Mode: free\nProducts Cap: 25]
    
    ActiveFree --> Catalog[4. Build Catalog\nUp to 4 photos, Sizes S/M/L, Bargain Bounds]
    Catalog --> SellUnits[5. Receive & Fulfill Orders\nPacking -> Out For Delivery]
    
    SellUnits --> Check10Units{Units Sold >= 10?}
    Check10Units -->|No < 10| SellUnits
    Check10Units -->|Yes >= 10| AutoLock[6. Monetization Lock Triggered!\nbillingMode -> subscription\nsubscriptionActive -> false\nNew Orders Blocked]
    
    AutoLock --> SubChoice[7. Vendor Chooses Plan\nBasic: 149, Standard: 249, Gold: 349]
    SubChoice --> UpiPay[8. Vendor Scans UPI QR\nPays & Enters 12-Digit UTR]
    UpiPay --> AdminSubApprove{9. Admin Verifies UTR\nadmin /subscriptions}
    AdminSubApprove -->|Approve| SubActive[10. Plan Activated for 30 Days IST\nCatalog Limits Expanded\nOrders Unblocked]
```

---

## 2. Vendor Onboarding & Authentication Deep Dive

### 2.1 Registration Code Details
- **Trigger**: Shopkeeper submits form via `locolo_vendors` mobile app (`/api/vendors/register`).
- **Controller**: `Backend/src/controllers/vendor.controller.js` (`registerShop`).
- **File Upload Middleware**: `uploadRegisterPhotos` handles `shopPhoto` and `paymentQr` up to 5MB.
- **Shop Identifier Generation**:
  ```javascript
  // Auto-increments human-readable identifier
  const count = await Vendor.countDocuments();
  const shopId = `SHOP_LKN_${String(count + 1).padStart(3, '0')}`;
  ```
- **Dual Password Security Storage**:
  1. **One-way Bcrypt**: Used for vendor login authentication (`passwordHash`).
  2. **Reversible AES-256-GCM Vault**: Encrypted using `PASSWORD_REVEAL_KEY` in `Backend/src/utils/passwordVault.js`:
     ```javascript
     const cipher = crypto.createCipheriv('aes-256-gcm', key, iv);
     let encrypted = cipher.update(plainPassword, 'utf8', 'hex');
     encrypted += cipher.final('hex');
     const authTag = cipher.getAuthTag().toString('hex');
     vendor.loginPassword = `${iv.toString('hex')}:${authTag}:${encrypted}`;
     ```
  > **Why**: Street shopkeepers frequently forget passwords. Platform admins need the capability to securely communicate their registered password over the counter or via WhatsApp without issuing destructive password overrides.

### 2.2 Admin Review & Reveal Operation
- In the Admin Panel (`admin/app/vendors/[id]/page.js`):
  1. Admin inspects shop photos, market location, owner mobile, and documents.
  2. To reveal the vendor's password, the admin clicks **Reveal Password** and must enter the system PIN (Default: `1111` or `ADMIN_PASSWORD_REVEAL_CODE`).
  3. API endpoint `POST /api/admin/vendors/:id/profile/reveal-password` decrypts the AES payload and returns the plaintext password.
  4. Clicking **Approve** sets `vendor.status = 'active'`, `approvedAt = new Date()`, and `approvedBy = admin._id`.

---

## 3. Catalog & Inventory Management

### 3.1 Sizing Matrix & Quantity Stock
Each product in Lane Cart can have multi-variant sizes configured in `sizes` array:
```json
[
  { "size": "S", "quantity": 10 },
  { "size": "M", "quantity": 25 },
  { "size": "L", "quantity": 15 },
  { "size": "XL", "quantity": 5 }
]
```
- Total product stock is dynamically computed as the sum of all size quantities (`totalStock = sum(sizes.quantity)`).
- When a customer purchases a specific size, the backend decrements that size's stock.

### 3.2 Bargaining Price Boundaries
To enable street bargaining in the mobile customer app, vendors specify:
- `price`: Default listed price (e.g. ₹999).
- `minPrice`: Floor price (minimum acceptable bargain, e.g. ₹799). If not set, defaults to 80% of listed price.
- `maxPrice`: Ceiling price (e.g. ₹1199). If not set, defaults to 120% of listed price.

---

## 4. The 10-Unit Sales Unlock & Monetization Engine

### 4.1 The Business Rule
1. **Free Initial Tier**: Newly approved vendors start in `billingMode: 'free'`.
2. **Sales Tracking**: With every delivered order, `recordOrderDelivered(vendorId, order)` in `billing.service.js` increments:
   - `completedOrdersCount += 1`
   - `unitsSold += countUnitsInOrder(order)`
3. **The 10-Unit Threshold**:
   - As long as `unitsSold < 10`, the vendor can list up to 25 products for free.
   - Once `unitsSold >= 10`, the method `maybeAutoEnableSubscriptionMode()` triggers automatically:
     ```javascript
     if (vendor.unitsSold >= 10 && !vendor.billingModeForcedFree) {
       vendor.billingMode = 'subscription';
       vendor.subscriptionActive = false;
       vendor.subscriptionActivatedAt = null;
       vendor.subscriptionExpiresAt = null;
       await vendor.save();
     }
     ```
4. **Order Block Enforcement**:
   - The vendor's status becomes `offlineDueToSubscription = true`.
   - `canVendorReceiveNewOrders()` returns `false` with blocked reason:
     *"Vendor sold 10+ product units. Subscribe and get admin approval before new orders can be assigned."*
   - Customers browsing the marketplace will see the shop as temporarily offline until subscription payment is approved.

### 4.2 Admin Overrides
- **Bypass 10-Unit Requirement**: Admin can set `subscriptionUnlockBypassed: true`, allowing early subscription upgrade.
- **Force Free Mode**: Admin can set `billingModeForcedFree: true`, keeping high-volume heritage partners permanently on free mode.

---

## 5. Subscription Plans & Payment Verification

### 5.1 Subscription Tiers Comparison
| Feature | Basic Plan | Standard Plan | Gold Plan |
| :--- | :--- | :--- | :--- |
| **Price** | ₹149 / 30 Days | ₹249 / 30 Days | ₹349 / 30 Days |
| **Max Products** | 25 Total | Unlimited Total | Unlimited Total |
| **Max Categories**| No Category Limit | 7 Categories | 15 Categories |
| **Products/Category**| Uncapped (up to 25) | 30 Products / Category | 45 Products / Category |
| **Target Vendor** | Small stalls / single-craft | Medium boutiques | Large heritage emporiums |

### 5.2 30-Day Indian Calendar Expiry Calculation
Subscriptions must not drift due to server timezone differences. `getSubscriptionExpiryDate()` in `billing.service.js` calculates exact IST 30-day validity:
```javascript
const IST_OFFSET_MS = 5.5 * 60 * 60 * 1000;
function getSubscriptionExpiryDate(fromDate = new Date()) {
  const ist = new Date(fromDate.getTime() + IST_OFFSET_MS);
  const expiryIstAsUtc = Date.UTC(
    ist.getUTCFullYear(),
    ist.getUTCMonth(),
    ist.getUTCDate() + 30,
    ist.getUTCHours(),
    ist.getUTCMinutes(),
    ist.getUTCSeconds(),
    ist.getUTCMilliseconds()
  );
  return new Date(expiryIstAsUtc - IST_OFFSET_MS);
}
```

### 5.3 UPI QR Payment & Verification Workflow
1. **Preview**: Vendor taps **Upgrade Plan** in `locolo_vendors`. App calls `GET /api/vendors/profile/subscription/preview?plan=standard`.
2. **Payload**: Backend generates an official NPCI-compliant UPI Intent payload:
   `upi://pay?pa=uzaifrocks27-1@oksbi&pn=UZAIF%20Khan&am=249.00&cu=INR&tn=Standard%20Plan%20SHOP_LKN_001`
3. **Pay**: Shopkeeper opens Google Pay / PhonePe / Paytm, pays ₹249, and receives a 12-digit bank UTR reference.
4. **Submit**: Vendor enters UTR in the app (`PATCH /api/vendors/profile/subscription/request/utr`). Creates `SubscriptionChangeRequest` with `status: 'pending'`.
5. **Admin Approval**: Admin reviews bank account credit against UTR in `admin/app/subscriptions/page.js` and clicks **Approve**.
6. **Result**:
   - `vendor.subscriptionPlan = plan`
   - `vendor.subscriptionActive = true`
   - `vendor.subscriptionActivatedAt = now`
   - `vendor.subscriptionExpiresAt = now + 30 days IST`
   - Shop immediately goes online and can receive new orders.

---

## 6. Vendor Order Fulfillment & Rider Dispatch Flow

### 6.1 Order Notification
When a customer places an order containing items from this vendor:
1. Order appears in `locolo_vendors` under **Orders** tab (`GET /api/vendors/cart-orders`).
2. Order items are filtered: Vendor only sees lines belonging to their shop (`vendorItems`).
3. Initial status is `placed`.

### 6.2 Packing (`confirming`)
Vendor taps **Start Packing**:
- Calls `PATCH /api/vendors/cart-orders/:id/status` with `{ "status": "confirming" }`.
- Notifies customer that shop is preparing the package.

### 6.3 Dispatch (`out_for_delivery`) & Rider Broadcast Engine
Vendor finishes packing and taps **Ready for Pickup / Out for Delivery**:
- Calls `PATCH /api/vendors/cart-orders/:id/status` with `{ "status": "out_for_delivery" }`.
- **System Actions**:
  1. Stamps shop phone (`vendor.mobile`) and address (`vendor.shopName, vendor.location, vendor.market`) onto the order.
  2. Sets `order.deliveryOfferOpen = true`.
  3. Broadcasts delivery offer to all active, online riders via `/api/riders/cart-orders?scope=available`.
  4. First rider to accept locks the order and navigates to the shop for pickup.

---

## 7. Return & Exchange Handling by Vendor

If a customer initiates a return within the 30-minute delivery window and Admin approves it:
1. Return request appears in `locolo_vendors` (`GET /api/vendors/returns`).
2. **Vendor chooses action** (`POST /api/vendors/returns/:id/choose`):
   - **Choice A: Return (Refund)**:
     - Vendor pays the product amount back to Lane Cart UPI.
     - Vendor submits UTR via `POST /api/vendors/returns/:id/utr`.
     - Admin verifies payment and releases refund to customer.
   - **Choice B: Exchange (Replacement)**:
     - Vendor marks returned product as received (`POST /api/vendors/returns/:id/exchange-step` with `{ "step": "received" }`).
     - Vendor packs replacement item and marks sent (`{ "step": "sent" }`).
     - Rider picks replacement and delivers to customer.
     - Admin marks exchange completed.
