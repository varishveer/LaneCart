# 03 — Complete API Reference Dictionary

> **Primary Audience**: AI Coding Assistants, Backend Developers, and Client Integration Engineers  
> **Server Base Port**: `http://localhost:9100` (or configured via `PORT` in `Backend/.env`)  
> **Protocol**: HTTP/1.1 RESTful JSON, Multipart Form-Data for media uploads.

---

## 1. Global API Conventions

### 1.1 Response Envelope Formats
Every response conforms to a standard JSON envelope:

#### Successful Response:
```json
{
  "success": true,
  "message": "Optional human-readable confirmation message",
  "data": { ... }
}
```

#### Error Response:
```json
{
  "success": false,
  "message": "Clear explanation of why the request failed",
  "error": "OPTIONAL_ERROR_CODE",
  "details": [ ... ]
}
```

### 1.2 Authentication Headers
| Stakeholder | Auth Header Format | Secret / Env Variable | Expiry |
| :--- | :--- | :--- | :--- |
| **Vendor** | `Authorization: Bearer <jwt>` | `JWT_SECRET` | 7 Days |
| **Delivery Rider** | `Authorization: Bearer <jwt>` | `RIDER_JWT_SECRET` | 30 Days |
| **Admin** | `Authorization: Bearer <jwt>` | `ADMIN_JWT_SECRET` | 1 Day |
| **Customer** | Header: `X-Device-Id: <uuid>` or query param `?deviceId=<uuid>` or Bearer Token | Optional `CustomerAccount` session | Persistent Device ID |

---

## 2. Public & System Endpoints

### 2.1 Health Check
- **`GET /health`**
  - **Auth**: None
  - **Description**: Verifies service status, DB connectivity, and active environments.
  - **Response 200/503**:
    ```json
    {
      "success": true,
      "message": "Lane Cart unified API is running",
      "services": ["vendors", "customers", "delivery"],
      "env": "development",
      "time": "2026-10-27T11:00:00.000Z",
      "db": { "readyState": 1, "host": "127.0.0.1", "name": "locolo" }
    }
    ```

### 2.2 Public Categories
- **`GET /api/categories`**
  - **Auth**: None
  - **Description**: Returns all globally active categories sorted by display order.
  - **Response 200**:
    ```json
    {
      "success": true,
      "data": {
        "categories": [
          { "id": "67...", "name": "Chikan & Embroidery", "slug": "chikan-embroidery", "icon": "shirt", "sortOrder": 1, "isActive": true }
        ]
      }
    }
    ```

### 2.3 Public Markets
- **`GET /api/markets`**
  - **Auth**: None
  - **Description**: Returns all active heritage Lucknow markets (Aminabad, Chowk, Hazratganj, etc.).
  - **Response 200**:
    ```json
    {
      "success": true,
      "data": {
        "markets": [
          { "id": "67...", "name": "Aminabad", "slug": "aminabad", "city": "Lucknow", "sortOrder": 1, "isActive": true }
        ]
      }
    }
    ```

### 2.4 Legal & Privacy Static Pages
- **`GET /privacy`** → Serves `Backend/public/legal/privacy.html`
- **`GET /terms`** → Serves `Backend/public/legal/terms.html`
- **`GET /legal/*`** → Static file serving for compliance documents

---

## 3. Vendor Authentication & Onboarding (`/api/auth` & `/api/vendors`)

### 3.1 Register Shop
- **`POST /api/vendors/register`**
  - **Content-Type**: `multipart/form-data`
  - **Form Fields**:
    - `shopName` (string, required): e.g. "Royal Chikan"
    - `ownerName` (string, required): e.g. "Ahmed Khan"
    - `mobile` (string, 10 digits, required): e.g. "9876543210"
    - `password` (string, min 6 chars, required)
    - `category` (string, required): Global category name
    - `market` (string, required): Heritage market name
    - `location` (string, required): Street address / shop number
    - `shopTagline` (string, optional)
    - `description` (string, optional)
  - **Files**:
    - `shopPhoto` (image, max 5MB, optional)
    - `paymentQr` (image, max 5MB, optional)
  - **Behavior**:
    - Generates human-readable `shopId` (`SHOP_LKN_...`).
    - Hashes password via bcrypt (`passwordHash`).
    - Encrypts plaintext password via AES-256-GCM using `PASSWORD_REVEAL_KEY` and stores in `loginPassword` for admin reveal.
    - Status defaults to `'pending'`.
  - **Response 201**:
    ```json
    {
      "success": true,
      "message": "Registration submitted. An admin will review and activate your shop.",
      "data": { "vendor": { "id": "...", "shopId": "SHOP_LKN_001", "status": "pending" } }
    }
    ```

### 3.2 Vendor Login
- **`POST /api/auth/login`**
  - **Body**: `{ "mobile": "9876543210", "password": "SecretPassword123" }`
  - **Behavior**:
    - Verifies bcrypt password.
    - Blocks login if `status === 'rejected'` or `status === 'suspended'`.
    - If `status === 'pending'`, allows login with read-only pending state notice.
    - Synchronizes 30-day subscription validity in IST.
  - **Response 200**:
    ```json
    {
      "success": true,
      "message": "Login successful",
      "data": {
        "token": "eyJhbGciOi...",
        "vendor": {
          "id": "67...",
          "shopId": "SHOP_LKN_001",
          "shopName": "Royal Chikan",
          "status": "active",
          "billing": { "billingMode": "free", "unitsSold": 3, "subscriptionUnlocked": false }
        }
      }
    }
    ```

### 3.3 Vendor Me (Session Validation)
- **`GET /api/auth/me`**
  - **Auth**: Bearer Vendor Token
  - **Response 200**: Returns current vendor profile and dynamic billing calculation.

---

## 4. Vendor Catalog & Inventory Management (`/api/vendors`)

### 4.1 Vendor Home Data
- **`GET /api/vendors/home`**
  - **Auth**: Bearer Vendor Token
  - **Response 200**: Returns shop info, top products, recent sales summary, and categories.

### 4.2 List Inventory
- **`GET /api/vendors/inventory?search=&category=&page=1&limit=50`**
  - **Auth**: Bearer Vendor Token
  - **Response 200**: Returns list of products owned by this vendor with stock details, size quantities, and status.

### 4.3 Create Product
- **`POST /api/vendors/inventory`**
  - **Auth**: Bearer Vendor Token
  - **Content-Type**: `multipart/form-data`
  - **Form Fields**:
    - `name` (string, required)
    - `category` (string, required)
    - `price` (number, required)
    - `description` (string, optional)
    - `minPrice` (number, optional, floor price for bargaining)
    - `maxPrice` (number, optional, ceiling price for bargaining)
    - `totalStock` (number, default: 0)
    - `sizes` (JSON string or form array, e.g. `[{"size":"S","quantity":5},{"size":"M","quantity":10}]`)
  - **Files**: `photos` (multiple files, maximum 4 images, max 5MB each).
  - **Plan Limit Validation**:
    - Basic plan: maximum 25 products total.
    - Standard plan: maximum 7 categories, 30 products/category.
    - Gold plan: maximum 15 categories, 45 products/category.
  - **Response 201**:
    ```json
    {
      "success": true,
      "message": "Product created successfully",
      "data": { "product": { "id": "...", "name": "Handmade Kurta", "price": 899, "photos": ["/uploads/products/123.jpg"] } }
    }
    ```

### 4.4 Update Product
- **`PATCH /api/vendors/inventory/:id`**
  - **Auth**: Bearer Vendor Token
  - **Content-Type**: `multipart/form-data`
  - **Form Fields**: Same as create product, partial updates supported.
  - **Files**: `photos` (new photos to append or replace).

### 4.5 Delete Product
- **`DELETE /api/vendors/inventory/:id`**
  - **Auth**: Bearer Vendor Token
  - **Response 200**: `{ "success": true, "message": "Product deleted" }`

---

## 5. Vendor Order & Fulfillment Operations (`/api/vendors`)

### 5.1 List Customer Cart Orders
- **`GET /api/vendors/cart-orders?status=&limit=50`**
  - **Auth**: Bearer Vendor Token
  - **Description**: Returns orders placed by customers containing items belonging to this vendor. Filters out items belonging to other shops.
  - **Response 200**:
    ```json
    {
      "success": true,
      "data": {
        "orders": [
          {
            "id": "67...",
            "orderNumber": "LC-261027-0012",
            "status": "placed",
            "customerName": "Rahul Verma",
            "customerMobile": "9876500000",
            "deliveryAddress": "Flat 302, Gomti Nagar, Lucknow",
            "vendorItems": [
              { "productId": "...", "name": "Chikan Saree", "price": 1499, "quantity": 1, "lineTotal": 1499 }
            ],
            "vendorItemCount": 1
          }
        ],
        "total": 1
      }
    }
    ```

### 5.2 Patch Cart Order Status (Vendor Dispatch)
- **`PATCH /api/vendors/cart-orders/:id/status`**
  - **Auth**: Bearer Vendor Token
  - **Body**: `{ "status": "confirming" }` OR `{ "status": "out_for_delivery" }`
  - **Rules**:
    - Setting `"confirming"` acknowledges the order and starts packing.
    - Setting `"out_for_delivery"` triggers the **Delivery Broadcast Engine**:
      1. Stamps shop phone and address on `CartOrder`.
      2. Sets `deliveryOfferOpen = true`.
      3. Broadcasts delivery offer to all online riders.
  - **Response 200**: `{ "success": true, "message": "Customer order status updated", "data": { "order": { ... } } }`

### 5.3 Price Bargaining Requests
- **`GET /api/vendors/price-requests`**
  - **Auth**: Bearer Vendor Token
  - **Description**: Customer price bids awaiting vendor review.
- **`PATCH /api/vendors/price-requests/:id`**
  - **Auth**: Bearer Vendor Token
  - **Body**: `{ "status": "accepted" }` OR `{ "status": "rejected", "vendorNote": "Best I can do is ₹750" }`

### 5.4 Return & Exchange Handling
- **`GET /api/vendors/returns`**
  - **Auth**: Bearer Vendor Token
  - **Description**: Returns approved by Admin requiring vendor action.
- **`POST /api/vendors/returns/:id/choose`**
  - **Body**: `{ "choice": "return" }` OR `{ "choice": "exchange" }`
- **`POST /api/vendors/returns/:id/utr`**
  - **Body**: `{ "utr": "123456789012" }` (Vendor submits UPI UTR after paying Lane Cart refund amount)
- **`POST /api/vendors/returns/:id/exchange-step`**
  - **Body**: `{ "step": "received" }` OR `{ "step": "sent" }`

---

## 6. Vendor Subscription Management (`/api/vendors/profile/subscription`)

### 6.1 Subscription Payment Preview
- **`GET /api/vendors/profile/subscription/preview?plan=standard`**
  - **Auth**: Bearer Vendor Token
  - **Description**: Returns UPI QR payload and pricing details.
  - **Pricing Matrix**:
    - `basic`: ₹149 / 30 days
    - `standard`: ₹249 / 30 days
    - `gold`: ₹349 / 30 days
  - **Response 200**:
    ```json
    {
      "success": true,
      "data": {
        "plan": "standard",
        "price": 249,
        "upiId": "uzaifrocks27-1@oksbi",
        "payeeName": "UZAIF Khan",
        "qrPayload": "upi://pay?pa=uzaifrocks27-1@oksbi&pn=UZAIF%20Khan&am=249.00&cu=INR&tn=Standard%20Plan%20SHOP_LKN_001"
      }
    }
    ```

### 6.2 Submit Subscription Upgrade Request
- **`POST /api/vendors/profile/subscription/request`**
  - **Auth**: Bearer Vendor Token
  - **Body**: `{ "plan": "standard" }`
  - **Response 201**: Creates pending `SubscriptionChangeRequest`.

### 6.3 Submit Payment UTR Reference
- **`PATCH /api/vendors/profile/subscription/request/utr`**
  - **Auth**: Bearer Vendor Token
  - **Body**: `{ "utr": "428910294821" }`
  - **Response 200**: Submits transaction ID for admin verification.

---

## 7. Customer API (`/api/customers`)

### 7.1 Marketplace Browsing & Search
- **`GET /api/customers/products?market=&category=&search=&minPrice=&maxPrice=&sort=&page=1&limit=20`**
  - **Auth**: Optional `X-Device-Id`
  - **Description**: Full-text fuzzy search and filtering across Lucknow markets.
- **`GET /api/customers/products/:id`**
  - **Auth**: Optional `X-Device-Id`
  - **Response 200**: Includes photos, sizes, stock, shop details, rating average, and verified reviews.
- **`GET /api/customers/shops?market=&search=`**
  - **Description**: List verified street shops in Lucknow.

### 7.2 Price Bargaining Flow
- **`POST /api/customers/price-requests`**
  - **Headers**: `X-Device-Id: <uuid>`
  - **Body**:
    ```json
    {
      "productId": "67a1...",
      "requestedPrice": 650,
      "quantity": 1
    }
    ```
  - **Rules**:
    - Floor: `product.minPrice` or 80% of listed price.
    - Ceiling: `product.maxPrice` or 120% of listed price.
    - Max 3 bid attempts. If 3 attempts rejected, locked for 24 hours.
    - When accepted, customer has 24 hours to add to cart at discounted price.
- **`GET /api/customers/price-requests/summary?productId=...`**
  - **Description**: Returns current bid attempt counter (1/3, 2/3, 3/3) and lock status.

### 7.3 Cart & Checkout
- **`GET /api/customers/cart`**
  - **Headers**: `X-Device-Id: <uuid>`
  - **Description**: Returns cart items, item subtotal, platform fee, and delivery charges.
- **`POST /api/customers/cart/items`**
  - **Headers**: `X-Device-Id: <uuid>`
  - **Body**: `{ "productId": "...", "quantity": 1, "size": "M" }`
- **`GET /api/customers/cart/checkout-quote?couponCode=FESTIVE50`**
  - **Description**: Returns dynamic fee quote, coupon discount breakdown, and final payable amount.
- **`POST /api/customers/cart/checkout`**
  - **Headers**: `X-Device-Id: <uuid>`
  - **Body**:
    ```json
    {
      "customerName": "Riya Sharma",
      "customerMobile": "9876512345",
      "deliveryAddress": "12, Shahnajaf Road, Hazratganj, Lucknow",
      "paymentMethod": "cod",
      "couponCode": "LUCKNOW10",
      "customerNote": "Please ring bell twice"
    }
    ```
  - **Response 201**: Creates `CartOrder` in `placed` status.

### 7.4 Customer Returns (30-Minute Window)
- **`GET /api/customers/cart-orders/:orderId/return-eligibility`**
  - **Headers**: `X-Device-Id: <uuid>`
  - **Response 200**: Checks if current time $\le$ `deliveredAt + 30 minutes`.
- **`POST /api/customers/cart-orders/:orderId/returns`**
  - **Headers**: `X-Device-Id: <uuid>`
  - **Body**: `{ "reason": "damaged", "comment": "Torn fabric at shoulder seam" }`

### 7.5 Verified Product Reviews
- **`POST /api/customers/products/:productId/reviews`**
  - **Headers**: `X-Device-Id: <uuid>`
  - **Body**: `{ "orderId": "67...", "rating": 5, "comment": "Authentic Aminabad chikan work!" }`
  - **Validation**: Enforces verified purchase check against completed `CartOrder`.
- **`GET /api/customers/products/:productId/reviews`**: List public reviews for a product.
- **`GET /api/customers/reviews/my`**: List all reviews submitted by this device ID.

### 7.6 Customer Authentication & Session (`/api/customers/auth`)
- **`POST /api/customers/auth/check-mobile`**: Check if mobile number is already registered.
- **`POST /api/customers/auth/register`**: Register customer account with name, mobile, password.
- **`POST /api/customers/auth/login`**: Authenticate customer and issue session token.
- **`POST /api/customers/auth/forgot-password`**: Submit password recovery request to admin.
- **`POST /api/customers/auth/change-password`**: Update customer password.
- **`GET /api/customers/auth/session`**: Check active session status.

### 7.7 Saved Delivery Addresses (`/api/customers/addresses`)
- **`GET /api/customers/addresses`**: Fetch all saved addresses for device ID.
- **`POST /api/customers/addresses`**: Save a new address (`label`, `line1`, `line2`, `landmark`, `city`, `pincode`, `isDefault`).
- **`PATCH /api/customers/addresses/:addressId/default`**: Set an address as default.
- **`DELETE /api/customers/addresses/:addressId`**: Delete a saved address.

### 7.8 Wishlist & Recent Views
- **`GET /api/customers/wishlist`**: Fetch saved wishlist items.
- **`POST /api/customers/wishlist/toggle`**: Atomically add or remove product from wishlist.
- **`DELETE /api/customers/wishlist/items/:productId`**: Remove product from wishlist.
- **`GET /api/customers/recent-views`**: Fetch customer browse history.
- **`POST /api/customers/recent-views`**: Push product snapshot into browse history.

### 7.9 "Find for Me" Product Hunt Enquiries & Enquiry Orders
- **`POST /api/customers/enquiries`**: Submit product hunt request (`productName`, `description`, `market`, `customerMobile`).
- **`POST /api/customers/enquiries/photo`**: Multipart upload reference photo for enquiry (Max 5MB).
- **`GET /api/customers/enquiries`**: List active customer enquiries and admin scout progress.
- **`POST /api/customers/enquiry-orders`**: Checkout item found by admin via enquiry.

### 7.10 Support Tickets & In-App UPI
- **`POST /api/customers/support-messages`**: Submit support query.
- **`GET /api/customers/support-messages`**: View ticket status and admin reply.
- **`GET /api/customers/payments/upi-config`**: Fetch platform UPI VPA configuration.
- **`POST /api/customers/payments/upi-request`**: Create customer UPI payment intent.
- **`POST /api/customers/payments/upi-confirm`**: Confirm customer UPI payment completion.

---

## 8. Delivery Partner (Rider) API (`/api/riders`)

### 8.1 Rider Auth & Profile
- **`POST /api/riders/register`**
  - **Content-Type**: `multipart/form-data`
  - **Form Fields**: `fullName`, `phone`, `password`, `vehicleType` (`'bike'|'scooter'|'ev'|'bicycle'`), `vehicleNumber`, `drivingLicenseNumber`, `upiId`
  - **Files**: `upiQr` (image)
  - **Status**: Registered with `status: 'pending'` until admin verification.
- **`POST /api/riders/login`**
  - **Body**: `{ "phone": "9876543210", "password": "RiderPassword123" }`
  - **Response 200**: Returns JWT token valid for 30 days (`RIDER_JWT_SECRET`).
- **`GET /api/riders/me`**: Get rider profile and KYC status.
- **`PATCH /api/riders/me`**: Update rider profile details.
- **`POST /api/riders/change-password`**: Update rider login password.
- **`POST /api/riders/forgot-password`**: Submit password reset request to admin.
- **`PATCH /api/riders/presence`**: Toggles active availability (`isOnline: true/false`).
- **`GET /api/riders/earnings`**: Summary of cash collected, completed orders, and delivery payouts.

### 8.2 Order Broadcasts & Acceptance
- **`GET /api/riders/cart-orders?scope=available`**: Returns unassigned broadcast orders with `deliveryOfferOpen = true`.
- **`POST /api/riders/cart-orders/:id/accept`**: Atomic assignment lock. First rider to accept claims the order.
- **`POST /api/riders/cart-orders/:id/reject`**: Soft decline. Hides offer from this rider while leaving pool open for others.
- **`POST /api/riders/cart-orders/:id/picked`**: Confirms pickup from vendor shop. Sets `riderPickedAt = now`.

### 8.3 Proof of Delivery & Door Payment Collection
- **`PATCH /api/riders/cart-orders/:id/delivered`**
  - **Content-Type**: `multipart/form-data`
  - **Files**: `proof` (mandatory photo taken at customer doorway)
  - **Form Fields**: `latitude`, `longitude` (mandatory GPS coordinates)
- **`GET /api/riders/cart-orders/:id/door-payment`**: Returns payment collection preview and dynamic UPI QR.
- **`POST /api/riders/cart-orders/:id/door-payment`**: Marks door collection complete (`cash` or `online` with screenshot).
- **`POST /api/riders/cart-orders/:id/unable-to-deliver`**: Records failed delivery attempt and returns order to pool.

### 8.4 Rider Returns & Coupons
- **`GET /api/riders/returns`**: List return/exchange pickup and delivery assignments.
- **`POST /api/riders/returns/:id/action`**: Update return assignment step.
- **`POST /api/riders/coupons/validate`**: Validate promo voucher code.
- **`POST /api/riders/coupons/redeem`**: Redeem promo voucher code.

---

## 9. Admin Control Center API (`/api/admin`)

### 9.1 Admin Auth & Dashboard
- **`POST /api/admin/login`**: Authenticate admin credentials, returns JWT (`ADMIN_JWT_SECRET`).
- **`GET /api/admin/me`**: Current admin profile info.
- **`GET /api/admin/dashboard`**: Platform summary KPI counters.
- **`GET /api/admin/overview`**: Delivery fleet and order fulfillment overview.

### 9.2 Vendor Management & Password Reveal
- **`GET /api/admin/vendors`**: List vendors with status filter (`pending`, `active`, `rejected`, `suspended`).
- **`POST /api/admin/vendors/:id/approve`**: Approve vendor application.
- **`POST /api/admin/vendors/:id/reject`**: Reject vendor with reason.
- **`POST /api/admin/vendors/:id/profile/reveal-password`**: Decrypt AES-256-GCM vendor password with security PIN.
- **`PATCH /api/admin/vendors/:id/profile/status`**: Update vendor operational status.
- **`PATCH /api/admin/vendors/:id/profile/billing-mode`**: Toggle `billingModeForcedFree` or `subscriptionUnlockBypassed`.
- **`PATCH /api/admin/vendors/:id/profile/reset-password`**: Reset vendor password directly.

### 9.3 Subscriptions Verification
- **`GET /api/admin/subscriptions`**: List pending subscription upgrade requests with vendor UTRs.
- **`POST /api/admin/subscriptions/:id/approve`**: Activate 30-day subscription for vendor in IST.
- **`POST /api/admin/subscriptions/:id/reject`**: Reject invalid UTR submission with explanation.

### 9.4 Delivery Fleet & Manual Dispatch
- **`GET /api/admin/riders`**: Fleet list, KYC status, and availability.
- **`POST /api/admin/riders/:id/approve`**: Approve delivery partner.
- **`POST /api/admin/riders/:id/reject`**: Reject delivery partner.
- **`POST /api/admin/riders/:id/suspend` / `unsuspend`**: Fleet suspension controls.
- **`POST /api/admin/delivery-orders/:id/assign`**: Manually assign rider to an order.
- **`POST /api/admin/delivery-orders/:id/unassign`**: Remove rider assignment from an order.
- **`POST /api/admin/delivery-orders/:id/open-offer`**: Push order into open broadcast pool.

### 9.5 Customer Orders, Charges & Platform Governance
- **`GET /api/admin/cart-orders`**: Master customer cart order fulfillment feed.
- **`PATCH /api/admin/cart-orders/:id/status`**: Override order status.
- **`PATCH /api/admin/cart-orders/:id/payment`**: Update payment settlement status.
- **`POST /api/admin/cart-orders/:id/send-to-vendor`**: Dispatch order transmission to vendor app.
- **`GET /api/admin/checkout-charges`**: List dynamic platform and delivery fee rules.
- **`POST /api/admin/checkout-charges`**: Create fee rule (`universal` or `category`).
- **`PATCH /api/admin/checkout-charges/:id`**: Update fee rule.
- **`DELETE /api/admin/checkout-charges/:id`**: Delete fee rule.
- **`GET /api/admin/coupons`**: List promotional coupon codes.
- **`POST /api/admin/coupons`**: Create discount coupon.
- **`PATCH /api/admin/coupons/:id`**: Update discount coupon.
- **`DELETE /api/admin/coupons/:id`**: Delete discount coupon.
- **`GET /api/admin/returns`**: List customer return requests.
- **`PATCH /api/admin/returns/:id`**: Adjudicate return / exchange request.
- **`GET /api/admin/reviews`**: List customer product reviews.
- **`PATCH /api/admin/reviews/:id/status`**: Approve or reject review.
- **`GET /api/admin/support-messages`**: List helpdesk tickets.
- **`PATCH /api/admin/support-messages/:id`**: Resolve ticket with admin reply.
- **`GET /api/admin/enquiries`**: List customer product hunt requests.
- **`PATCH /api/admin/enquiries/:id`**: Update scout status.
- **`GET /api/admin/enquiry-orders`**: List orders originating from enquiries.
- **`GET /api/admin/settlements`**: View rider settlement records.
- **`POST /api/admin/riders/:id/settlements`**: Record cash settlement payout for a rider.
- **`GET /api/admin/password-resets`**: List customer account password reset requests.
- **`PATCH /api/admin/password-resets/:id`**: Complete or reject customer password reset.
- **`GET /api/admin/rider-password-resets`**: List rider password reset requests.
- **`PATCH /api/admin/rider-password-resets/:id`**: Complete or reject rider password reset.

