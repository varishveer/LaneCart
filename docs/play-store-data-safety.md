# Google Play — Data Safety form answers (Lane Cart)

Use this when filling **Play Console → App content → Data safety** for each app listing.

**Apps covered**
- **Lane Cart Vendors** (`locolo_vendors`)
- **Lane Cart** customer app (`locolo_customers`)

**Before you submit**
1. Host a public **Privacy Policy URL** (Play requires a link; in-app text alone is not enough).
   - **Customers (live on Customers Backend):**  
     - Privacy: `https://api.lanecart.app/privacy`  
     - Terms: `https://api.lanecart.app/terms`  
   - Local test: `http://<your-lan-ip>:2100/privacy` and `/terms`
   - Vendors (optional separate page): `https://lanecart.app/vendor-privacy` when you host it.
2. Set **support email**: `support@lanecart.in`
3. Answers below match **current code** (no Firebase / Crashlytics / ads SDK). If you add analytics later, update this form.

---

## Section A — Top-level questions (both apps)

| Question | Answer |
|----------|--------|
| Does your app collect or share any of the required user data types? | **Yes** |
| Is all of the user data collected by your app encrypted in transit? | **Yes** (API over HTTPS in production) |
| Which of the following methods of account creation does your app support? | **Username and password** (mobile + password) |
| Do you provide a way for users to request that their data is deleted? | **Yes** (Help & Support → contact support; account deletion described in Privacy Policy) |
| Is this app primarily directed at children? | **No** (18+ vendors; customers 18+ or supervised) |
| Does your app sell user data to third parties? | **No** |

**Optional / advanced**
- Independent security review: **No** (unless you complete one)
- Families / Designed for children: **No**

---

## Section B — Lane Cart **Vendors** app

### Data collected — check these types

#### Personal info

| Data type | Collected | Shared | Ephemeral | Required | Purpose |
|-----------|-----------|--------|-----------|----------|---------|
| **Name** (owner name) | Yes | Yes | No | Yes (registration) | App functionality, Account management |
| **Phone number** | Yes | Yes | No | Yes | App functionality, Account management, Fraud prevention |
| **User IDs** (vendor / shop ID) | Yes | Yes | No | Yes | App functionality, Account management |

- **Shared with:** Other users (customers see shop name / contact needed for orders), Service providers (hosting / backend).
- **Not collected:** Email (not in vendor registration today), Address book, Political/religious beliefs, etc.

#### Financial info

| Data type | Collected | Shared | Ephemeral | Required | Purpose |
|-----------|-----------|--------|-----------|----------|---------|
| **Other financial info** (Shop UPI ID, subscription UTR reference) | Yes | No* | No | UPI ID: Yes at registration; UTR: when paying subscription | App functionality, Fraud prevention |

\* UTR / UPI ID is used for **Lane Cart admin verification only**, not sold or used for ads.

#### Photos and videos

| Data type | Collected | Shared | Ephemeral | Required | Purpose |
|-----------|-----------|--------|-----------|----------|---------|
| **Photos** (shop photo, product images, payment QR) | Yes | Yes (shop + product photos shown to customers) | No | Shop photo: Yes; products: when listing | App functionality |

#### Location

| Data type | Collected | Shared | Purpose |
|-----------|-----------|--------|---------|
| **Approximate location** (market / shop area as **text**, e.g. “Aminabad”) | Yes | Yes (shown to customers) | App functionality |
| **Precise location** (GPS) | **No** | — | — |

> Vendor app does **not** request GPS permission. Only text location / market fields.

#### App activity

| Data type | Collected | Shared | Purpose |
|-----------|-----------|--------|---------|
| **Other user-generated content** (product listings, inventory, order status updates) | Yes | Yes (products public to customers) | App functionality |
| **Other actions** (support messages) | Yes | No | Customer support |

#### Account management / security

| Data type | Collected | Shared | Purpose |
|-----------|-----------|--------|---------|
| **Passwords** | Yes (stored hashed server-side; session token in secure storage on device) | No | Account management |

#### Not collected (leave unchecked)

- Email, Contacts, Calendar, SMS, Web browsing history
- Precise location, Device location history
- Payment card numbers, bank account numbers (UPI handled outside app; only reference stored)
- Crash logs / Diagnostics (no SDK integrated today)
- Device or other IDs (no advertising ID; no separate device ID sent from vendor app)
- Health, Fitness, Messages (SMS), Audio files

### Data handling (per collected type)

For each type above, in Play Console also mark:

| Handling | Value |
|----------|-------|
| Data encrypted in transit | **Yes** |
| Data deletion requested | **Users can request deletion** (Privacy Policy §10) |
| Data collection optional vs required | Mark **Required** for account fields; product photos **optional** until listing |

### Third-party sharing summary (Vendors)

| Shared? | Detail |
|---------|--------|
| **Yes — other users** | Shop name, location text, product info, limited contact for order fulfilment |
| **Yes — service providers** | Cloud / database hosting (your backend + MongoDB) |
| **No — sold** | We do not sell data |
| **No — ads / analytics partners** | No ad or analytics SDK in current build |

---

## Section C — Lane Cart **Customer** app

### Data collected — check these types

#### Personal info

| Data type | Collected | Shared | Ephemeral | Required | Purpose |
|-----------|-----------|--------|-----------|----------|---------|
| **Name** | Yes | Yes | No | Optional (guest checkout allowed) | App functionality, Account management |
| **Email address** | Yes | No | No | Optional | Account management |
| **Phone number** | Yes | Yes | No | Required for orders | App functionality, Delivery, Account management |
| **User IDs** (account ID) | Yes | No | No | Yes when signed in | Account management |

#### Financial info

| Data type | Collected | Shared | Purpose |
|-----------|-----------|--------|---------|
| **Purchase history** | Yes | No* | App functionality |
| **Other financial info** (payment method COD/UPI, UPI transaction reference if paid via UPI) | Yes | No* | App functionality, Fraud prevention |

\* Shared only with **vendors / delivery** as needed to fulfil the order (not sold).

#### Location

| Data type | Collected | Shared | Purpose |
|-----------|-----------|--------|---------|
| **Address** (delivery addresses: street, pincode, city) | Yes | Yes (vendor + delivery) | App functionality, Delivery |
| **Precise location** (GPS) | **No** | — | — |

> **Important:** Customer app **does not** declare `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` in `AndroidManifest.xml`. Market selection (e.g. Aminabad) is **manual text**, not GPS.  
> **Do not** check “Precise location” or “Approximate location (device)” in Data safety.  
> In-app + hosted Privacy Policy §6 match this (addresses / market text only; no GPS).

#### Photos and videos

| Data type | Collected | Shared | Purpose |
|-----------|-----------|--------|---------|
| **Photos** (enquiry / price-request images) | Yes | Yes (with vendor / admin for enquiry) | App functionality |

#### App activity

| Data type | Collected | Shared | Purpose |
|-----------|-----------|--------|---------|
| **App interactions** (wishlist, recently viewed, cart) | Yes | No | App functionality |
| **Other user-generated content** (enquiries, order notes) | Yes | Yes (vendors) | App functionality, Customer support |

#### Device or other IDs

| Data type | Collected | Shared | Purpose |
|-----------|-----------|--------|---------|
| **Device or other IDs** (anonymous `deviceId` for guest cart / wishlist) | Yes | No | App functionality, Fraud prevention |

#### Account management / security

| Data type | Collected | Shared | Purpose |
|-----------|-----------|--------|---------|
| **Passwords** | Yes (hashed on server) | No | Account management |

#### Not collected (leave unchecked)

- Contacts, SMS, Calendar, Web history
- GPS / device location
- Payment card numbers, UPI PIN, bank credentials (UPI apps handle payment; app may store confirmation / reference only)
- Crash logs / Diagnostics (no SDK today)
- Health, Fitness, Political info, etc.

### Data handling (Customer)

Same as vendors: **encrypted in transit**, **deletion available**, mark required vs optional per field.

### Third-party sharing summary (Customer)

| Shared? | Detail |
|---------|--------|
| **Yes — other users** | Name, phone, delivery address, order details → vendors & delivery partners |
| **Yes — service providers** | Backend hosting |
| **No — sold** | We do not sell data |
| **No — ads / analytics** | None in current build |

---

## Section D — Permissions ↔ Data safety (quick map)

### Vendors (`AndroidManifest.xml`)
- `INTERNET` — API calls
- `CAMERA` — shop / product photos
- No storage permission (image picker handles media access on newer Android)

### Customer (`AndroidManifest.xml`)
- `INTERNET`
- `CAMERA` — enquiry photos
- `READ_MEDIA_IMAGES` / `READ_EXTERNAL_STORAGE` (≤ API 32) — gallery pick
- UPI intent queries (PhonePe, GPay, etc.) — **payment leaves app**; no card data collected

---

## Section E — Play Console copy-paste snippets

### Security practices (short description, if asked)

> Lane Cart uses HTTPS for API communication, bcrypt-hashed passwords on the server, and secure on-device storage for login sessions. We do not sell personal data. Users can contact support to update or delete their account, subject to legal record-keeping for orders and payments.

### Data deletion

> Users can request account deletion via Help & Support in the app or by emailing support@lanecart.in. Some order, payment, and fraud-prevention records may be retained as required by law.

---

## Section F — Checklist before publishing

- [x] Public privacy policy URL prepared (`https://api.lanecart.app/privacy`) — see `docs/legal-urls.md`
- [x] **Customers Data safety answers** prepared — see `docs/customers-play-data-safety.md` (**Problem #11**)
- [ ] Paste Privacy URL + submit Data safety in Play Console (when listing exists)
- [ ] Vendor production API uses HTTPS (`usesCleartextTraffic` should be `false` for release)
- [ ] Data safety answers submitted **separately** for Vendors and Customer listings
- [ ] Store listing mentions UPI / manual admin flows where relevant
- [ ] If you add Firebase Analytics / Crashlytics later → re-open Data safety and add **Diagnostics** / **Analytics**

---

*Generated from Lane Cart codebase audit. Last updated: July 2026.*
*Customers #11 walkthrough: `docs/customers-play-data-safety.md`*
