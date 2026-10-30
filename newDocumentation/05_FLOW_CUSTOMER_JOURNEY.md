# 05 — Customer Journey, Bargaining & Order Flow

> **Focus**: Complete customer experience: persistent device identity, marketplace discovery, interactive price bargaining slider, cart & dynamic checkout quote, COD/UPI checkout, 30-minute return window, verified purchase reviews, and "Find for Me" product hunt enquiries.

---

## 1. Customer Journey Architecture

```mermaid
flowchart TD
    AppLaunch[1. App Launch\nGenerate / Restore deviceId UUID] --> Browse[2. Browse Heritage Markets\nAminabad, Chowk, Hazratganj]
    Browse --> ProductDetail[3. Product View\nImages, Sizing Matrix, Reviews]
    
    ProductDetail --> Choice{Purchase Method}
    Choice -->|Instant Buy| AddCart[Add to Cart\nat Listed Price]
    Choice -->|Bargain Price| BargainSlider[4. Bargain Slider\nMin 80% to Max 120%]
    
    BargainSlider --> BidSubmit[Submit Bid Request\nAttempt 1 of 3]
    BidSubmit --> VendorReview{Vendor Review}
    VendorReview -->|Rejected < 3 bids| RetryBid[Adjust Price & Try Again]
    RetryBid --> BargainSlider
    VendorReview -->|Rejected 3 times| BidLock[Locked for 24 Hours\nMust Buy at Listed Price]
    VendorReview -->|Accepted| BidWin[5. Bid Accepted!\n24-Hour Locked Discount Price]
    BidWin --> AddCart
    
    AddCart --> Quote[6. Checkout Quote\nPlatform Fee + Delivery + Coupon]
    Quote --> OrderPlaced[7. Order Placed\nCOD or Door UPI]
    
    OrderPlaced --> Delivered[8. Rider Delivers Order]
    Delivered --> ReturnWindow{Within 30 Mins?}
    ReturnWindow -->|Yes Damaged| RequestReturn[9. Request Return / Exchange\nDamaged Proof Photo]
    ReturnWindow -->|No > 30 Mins| ReviewOnly[10. Verified Review Only\n1-5 Stars + Feedback]
```

---

## 2. Customer Identity & Session Management

### 2.1 Frictionless Device Identity
- Customer app (`locolo_customers`) does **not** force users to register or log in before browsing, bargaining, or adding to cart.
- On first launch, the app generates a UUID v4 string and stores it in `SharedPreferences` (`deviceId`).
- All device-specific data is tied to this `deviceId`:
  - Active Cart (`Cart` collection)
  - Wishlist (`Wishlist` collection)
  - Recently Viewed Products (`RecentView` collection)
  - Price Bargaining Threads (`PriceRequest` collection)
  - Delivery Addresses (`Address` collection)

### 2.2 Optional Customer Account
- Customers who wish to sync history across phones or save payment credentials can register via mobile number (`/api/customers/auth/register`).
- Creates a `CustomerAccount` record with bcrypt password hashing.
- Password resets are handled via `PasswordResetRequest`, where an admin verifies identity and assists with recovery.

---

## 3. The Street Price Bargaining Engine (Bid Slider)

One of Lane Cart's signature features is simulating the authentic street shopping experience of Lucknow, where customers negotiate prices directly with shopkeepers.

### 3.1 The Math & Bounds Rules
In `Backend/Customers Backend/src/services/priceRequest.service.js`:
1. **Floor Price (`minPrice`)**:
   - If product defines `minPrice`, uses that value.
   - Otherwise defaults to **80% of listed price** (`Math.round(listed * 0.8)`).
2. **Ceiling Price (`maxPrice`)**:
   - If product defines `maxPrice`, uses that value.
   - Otherwise defaults to **120% of listed price** (`Math.round(listed * 1.2)`).
3. **Customer Bid Slider (`BargainSliderWidget`)**:
   - The UI slider allows increments of ₹5 or ₹10 between `minPrice` and `maxPrice`.

### 3.2 Bid Limits & 24-Hour Anti-Spam Lock
- **Maximum Attempts**: Customer gets **3 chances** per product (`MAX_BID_ATTEMPTS = 3`).
- **If Rejected 3 Times**:
  ```javascript
  if (row.rejectCount >= MAX_BID_ATTEMPTS) {
    row.status = 'rejected';
    row.lockedUntil = new Date(Date.now() + 24 * 60 * 60 * 1000);
    row.customerMessage = 'You have used all 3 bid chances on this product. Buy at the average listed price for the next 24 hours.';
  }
  ```
- **If Accepted**:
  - The vendor (or admin) marks status as `accepted`.
  - Sets `acceptedPriceExpiresAt = new Date(Date.now() + 24 * 60 * 60 * 1000)`.
  - The customer has **24 hours** to add the item to cart and checkout at the negotiated discounted price.

### 3.3 Cart Integration with Accepted Bids
When a customer adds an item to cart (`POST /api/customers/cart/items`), the cart controller checks `PriceRequest`:
```javascript
const activeBid = await findAcceptedBid(deviceId, productId);
const unitPrice = (activeBid && !isExpired(activeBid)) 
  ? activeBid.requestedPrice 
  : product.price;
```
This guarantees the negotiated price is honored during checkout!

---

## 4. Cart, Dynamic Fee Quoting & Checkout

### 4.1 Cart Data Structure
Items in the cart record product ID, quantity, selected size (e.g. `'M'`), and snapshot price.

### 4.2 Checkout Quote Engine (`getCheckoutQuote`)
Before placing an order, the customer app requests a dynamic quote:
- **`GET /api/customers/cart/checkout-quote?couponCode=FESTIVE50`**
- **Calculations**:
  1. **Item Subtotal**: Sum of `(price * quantity)` across all cart lines.
  2. **Platform Fee**: Admin-configured fee in `CheckoutCharge` (or fallback env `CHECKOUT_PLATFORM_FEE`).
  3. **Delivery Charges**: Flat or distance-based fee configured in `CheckoutCharge`.
  4. **Coupon Discount**:
     - Percentage discounts with optional max cap (`discountPercentage`, `maxDiscount`).
     - Flat rupee discounts (`flatDiscount`).
     - Minimum cart value validation (`minCartValue`).
  5. **Final Total Payable**:
     $$\text{Total} = \text{Subtotal} + \text{Platform Fee} + \text{Delivery Charges} - \text{Coupon Discount}$$

### 4.3 Order Placement (`postCheckout`)
- **Payment Methods Supported**:
  - `cod`: Cash on delivery (rider collects cash at door).
  - `upi`: Online payment (rider displays dynamic UPI QR at customer door).
- **Execution**:
  1. Validates that all shops with items in cart are active and compliant.
  2. Decrements product inventory and size stock counters.
  3. Generates readable order number: `LC-YYMMDD-XXXX` (e.g. `LC-261027-0005`).
  4. Creates `CartOrder` with status `'placed'`.
  5. Clears active cart.

---

## 5. Post-Delivery Operations: Returns & Reviews

### 5.1 The 30-Minute Return Window
To protect small street shopkeepers from fraudulent returns while ensuring customer confidence for broken items, Lane Cart enforces a strict **30-minute return window**:

$$\text{Eligibility} = \text{Current Time} \le (\text{Order Delivered At} + 30\text{ minutes})$$

- Handled in `Backend/Customers Backend/src/services/returnRequest.service.js`.
- **Allowed Reasons**:
  - Damaged product on delivery (customer must upload photo proof).
  - Wrong item delivered.
- After 30 minutes, `GET /api/customers/cart-orders/:orderId/return-eligibility` returns `isEligible: false`, and return creation is blocked.

### 5.2 Return Resolution Flow
1. Customer submits return (`POST /api/customers/cart-orders/:orderId/returns`).
2. Admin reviews photo in Next.js control panel and approves.
3. Vendor chooses:
   - **Refund**: Vendor pays refund amount to Lane Cart UPI, submits UTR. Admin credits customer.
   - **Exchange**: Vendor confirms receipt of old item, dispatches replacement via rider.

### 5.3 Enforced Verified Product Reviews
- Customer reviews can **only** be submitted if the customer has an actual delivered order containing that product (`isVerifiedPurchase: true`).
- Code validation in `Backend/Customers Backend/src/controllers/review.controller.js`:
  ```javascript
  const verifiedOrder = await CartOrder.findOne({
    _id: orderId,
    deviceId: deviceId,
    status: 'delivered',
    'items.productId': productId
  });
  if (!verifiedOrder) {
    throw new AppError('Only customers with a delivered purchase can review this product', 403);
  }
  ```
- Customers rate 1 to 5 stars with optional feedback text.

---

## 6. "Find for Me" (Customer Enquiry / Product Hunt)

For unique street finds that are not yet cataloged on the platform:
1. Customer snaps a photo of a dress, handicraft, or jewelry seen in Lucknow markets (`locolo_customers` Enquiry tab).
2. Uploads photo via `POST /api/customers/enquiries/photo`.
3. Submits enquiry with description, target market (e.g. Aminabad), and expected budget.
4. Admins and registered vendors review enquiries in the admin panel and vendor app.
5. If a vendor has the item in stock, they send an offer price directly to the customer.
6. Customer can convert the enquiry directly into an `EnquiryOrder`.
