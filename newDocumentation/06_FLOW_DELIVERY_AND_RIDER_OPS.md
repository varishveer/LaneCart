# 06 — Delivery Partner & Rider Operations Flow

> **Focus**: Complete delivery fleet lifecycle: rider registration & KYC verification, online presence toggle, open offer broadcast engine, atomic acceptance, vendor pickup, geo-tagged photo proof of delivery, door payment collection (Cash vs. UPI), delivery exception handling, and earnings settlements.

---

## 1. High-Level Rider Operational Flow

```mermaid
flowchart TD
    RiderReg[1. Rider Registers in locolo_delivery\nKYC, Vehicle, UPI QR Upload] --> Pending[Status: pending]
    Pending --> AdminApprove{2. Admin Reviews Fleet\nadmin /riders}
    AdminApprove -->|Approve| ActiveRider[3. Status: active\n30-Day JWT Session]
    
    ActiveRider --> ToggleOnline[4. Rider Toggles 'Go Online'\nPATCH /api/riders/presence]
    ToggleOnline --> PollOffers[5. Poll Available Pool\nscope=available]
    
    VendorDispatch[Vendor Marks Order Out For Delivery\ndeliveryOfferOpen = true] --> BroadcastPool[(Open Offer Pool)]
    BroadcastPool --> PollOffers
    
    PollOffers --> Decision{Rider Action}
    Decision -->|Decline| SoftReject[Soft Decline\nAdded to declinedByRiderIds\nOffer stays open for others]
    Decision -->|Accept| AtomicClaim[6. Atomic Accept Lock\nFirst Rider Claims Order\ndeliveryOfferOpen -> false]
    
    AtomicClaim --> VendorPickup[7. Navigate to Shop\nInspect Items -> Mark Picked]
    VendorPickup --> CustomerDoor[8. Navigate to Customer Door]
    
    CustomerDoor --> AttemptCheck{Delivery Successful?}
    AttemptCheck -->|No Unreachable / Refused| UnableDeliver[9. Unable To Deliver\nRecord Reason -> Release Order Back to Pool]
    UnableDeliver --> BroadcastPool
    
    AttemptCheck -->|Yes Success| PhotoProof[10. Capture Door Photo + GPS Coordinates\nPATCH /cart-orders/:id/delivered]
    PhotoProof --> DoorCollect[11. Door Payment Collection\nPreview Dynamic UPI QR or Take Cash]
    DoorCollect --> Complete[12. Payment Confirmed\nOrder Closed & Earning Credited]
```

---

## 2. Rider Onboarding, KYC & Availability

### 2.1 Registration Code Details
- **Trigger**: Delivery partner registers via `locolo_delivery` (`/api/riders/register`).
- **Controller**: `Backend/Delivery Backend/src/controllers/rider.controller.js` (`postRegister`).
- **Payload & Media**:
  - `fullName`, `phone`, `password`, `vehicleType` (`'bike'|'scooter'|'ev'|'bicycle'`), `vehicleNumber`, `drivingLicenseNumber`, `upiId`.
  - `upiQr`: QR code image stored in `Delivery Backend/uploads/` via Multer.
- **Security**: Password hashed using bcrypt. Initial status is set to `'pending'`.
- **JWT Auth**: Tokens signed using `RIDER_JWT_SECRET` with 30 days validity (`RIDER_JWT_EXPIRES_IN=30d`).

### 2.2 Online Presence Toggle
In `Backend/Delivery Backend/src/services/deliveryOrder.service.js`:
- Only approved (`status === 'active'`) riders can toggle availability.
- Calls `PATCH /api/riders/presence` with `{ "isOnline": true }`.
- Sets `rider.isOnline = true` and `rider.lastOnlineAt = new Date()`.
- When offline, riders cannot accept offers or receive broadcast pushes.

---

## 3. The Open Offer Broadcast & Atomic Acceptance Engine

### 3.1 Broadcast Trigger
When any vendor in Lucknow marks an order as `out_for_delivery`:
1. `stampVendorPickupOnOrder()` copies shop contact info (`vendorPhone`, `vendorAddress`) onto the `CartOrder`.
2. Sets `order.deliveryOfferOpen = true`.
3. The order becomes immediately discoverable to all online riders.

### 3.2 Fetching Available Offers
Riders poll or listen to `/api/riders/cart-orders?scope=available`.
The database query filters:
```javascript
const filter = {
  deliveryOfferOpen: true,
  $or: [
    { assignedRiderId: null },
    { assignedRiderId: { $exists: false } }
  ],
  status: { $in: ['confirming', 'out_for_delivery'] },
  declinedByRiderIds: { $nin: [riderId] }
};
```

### 3.3 Soft Decline vs. Atomic Acceptance
- **Soft Decline (`POST /api/riders/cart-orders/:id/reject`)**:
  - Appends `rider._id` to `order.declinedByRiderIds`.
  - Hides the order card from this specific rider's feed.
  - **Crucial**: Leaves `deliveryOfferOpen = true` so other nearby riders can still accept.
- **Atomic Acceptance (`POST /api/riders/cart-orders/:id/accept`)**:
  - Prevents race conditions where two riders tap "Accept" simultaneously:
  ```javascript
  const updated = await CartOrder.findOneAndUpdate(
    {
      _id: orderId,
      deliveryOfferOpen: true,
      $or: [{ assignedRiderId: null }, { assignedRiderId: { $exists: false } }],
      status: { $in: ['confirming', 'out_for_delivery'] },
      declinedByRiderIds: { $nin: [rider._id] }
    },
    {
      $set: {
        assignedRiderId: rider._id,
        assignedRiderName: rider.fullName || 'Rider',
        assignedRiderPhone: rider.phone || '',
        riderAcceptedAt: new Date(),
        deliveryOfferOpen: false,
        status: 'out_for_delivery'
      }
    },
    { new: true }
  );
  if (!updated) {
    throw new AppError('Order was already accepted by another rider or is unavailable', 409);
  }
  ```

---

## 4. Vendor Pickup & Customer Door Delivery

### 4.1 Shop Pickup
1. Rider navigates to vendor shop using `order.vendorAddress` and `order.vendorPhone`.
2. Inspects packed items against order checklist.
3. Taps **Mark Picked Up** (`POST /api/riders/cart-orders/:id/picked`). Sets `riderPickedAt = now`.

### 4.2 Door Delivery with Mandatory Photo Proof & Geo-Stamping
When the rider reaches the customer address:
- **Endpoint**: `PATCH /api/riders/cart-orders/:id/delivered`
- **Enforced Security Checks**:
  1. Rider must have previously marked the order as picked (`order.riderPickedAt`).
  2. Camera photo file (`proof`) is mandatory (`/uploads/delivery-proofs/...`).
  3. Real device GPS latitude and longitude are mandatory (`geolocator` plugin):
     ```javascript
     const lat = Number(latitude);
     const lng = Number(longitude);
     if (!Number.isFinite(lat) || !Number.isFinite(lng)) {
       throw new AppError('Delivery location (latitude/longitude) is required', 400);
     }
     ```
  4. Stores snapshot in `order.deliveryProof`:
     ```javascript
     order.deliveryProof = {
       imageUrl: proofImageUrl,
       latitude: lat,
       longitude: lng,
       capturedAt: new Date()
     };
     order.status = 'delivered';
     ```

---

## 5. Door Payment Collection (Cash vs. Dynamic UPI QR)

Once the delivery photo is recorded, the order status is `delivered`, but payment must be collected before the order closes.

### 5.1 Door Payment Preview (`GET /cart-orders/:id/door-payment`)
The backend generates an official UPI QR Intent string formatted specifically for door payment:
```javascript
function buildDoorUpiQrPayload({ upiId, payeeName, amount, note }) {
  const amountStr = Number(amount).toFixed(2);
  const params = [
    `pa=${encodeURIComponent(upiId.trim())}`,
    `pn=${encodeURIComponent(payeeName.trim())}`,
    `am=${amountStr}`,
    `mam=${amountStr}`,
    'cu=INR',
    `tn=${encodeURIComponent(note.trim())}`
  ];
  return `upi://pay?${params.join('&')}`;
}
```
The rider app renders this as a scannable QR code on screen.

### 5.2 Confirming Payment (`POST /cart-orders/:id/door-payment`)
- **Option 1: Cash on Delivery (`method: 'cash'`)**:
  - Customer hands physical cash to rider.
  - Rider selects "Cash Collected".
  - Sets `order.paymentMethod = 'cod'`, `order.paymentStatus = 'paid'`.
- **Option 2: Online UPI at Door (`method: 'online'`)**:
  - Customer scans rider's on-screen QR or pays Lane Cart UPI directly.
  - **Mandatory Verification**: Rider must take a photo screenshot of the customer's successful UPI screen (`proof` file upload).
  - Stored in `/uploads/payment-proofs/`.
  - Sets `order.paymentMethod = 'upi'`, `order.paymentStatus = 'paid'`.

---

## 6. Delivery Exceptions: Unable to Deliver

If a customer is unreachable, address is invalid, or customer refuses delivery:
- Rider taps **Unable to Deliver** in `locolo_delivery`.
- Calls `POST /api/riders/cart-orders/:id/unable-to-deliver`.
- **Allowed Reasons**:
  - `'customer_unavailable'`
  - `'wrong_address'`
  - `'customer_refused'`
  - `'unreachable'`
  - `'other'` (requires short text note)
- **Automatic Recovery Action**:
  1. Records attempt in `order.deliveryAttempts` array with rider name, timestamp, and whether items were picked.
  2. Sets `order.lastDeliveryFailureReason = reason`.
  3. Adds this rider to `declinedByRiderIds` so they do not immediately re-receive the same order.
  4. **Releases Order**:
     - `assignedRiderId = null`
     - `deliveryOfferOpen = true`
     - Status resets to `out_for_delivery` or `confirming`.
  5. The order reappears in the open pool for other riders or admin intervention!

---

## 7. Rider Earnings & Admin Settlements

### 7.1 Rider Payout Structure
- Default rider delivery payout is configured via `DEFAULT_RIDER_EARNING` (Default: **₹40 per delivered order**).
- Rider cash collections (from COD orders) are tracked against their account.
- **Settlement Equation**:
  $$\text{Net Balance} = (\text{Total Rider Delivery Fees Earned}) - (\text{Total COD Cash Collected at Door})$$
- If the balance is negative, the rider owes cash to the platform.
- If the balance is positive, the platform settles payouts to the rider's registered UPI ID.

### 7.2 Recording Settlements
Admins record bank transfers or cash handovers in `admin/app/riders/[id]/page.js` (`POST /api/admin/riders/:id/settlements`), recording transaction reference, amount, and settling accountant name.
