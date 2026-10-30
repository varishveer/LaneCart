# Problem #11 — Customers app Data Safety (Play Console)

This is **not an app-code change**. You complete it in **Google Play Console**.

Use this guide **only for the Lane Cart customer listing** (`locolo_customers`).

---

## 0) Prerequisites (already prepared in repo)

| Item | Value |
|------|--------|
| Privacy Policy URL | `https://api.lanecart.app/privacy` |
| Terms of Service URL | `https://api.lanecart.app/terms` |
| Support email | `support@lanecart.in` |
| Local preview | `http://127.0.0.1:2100/privacy` (Customers Backend running) |

Open Play Console → your **Customer** app → **App content** → **Data safety**.

---

## 1) Overview answers

| Play question | Select / type |
|---------------|----------------|
| Does your app collect or share any of the required user data types? | **Yes** |
| Is all of the user data collected by your app encrypted in transit? | **Yes** |
| Do you provide a way for users to request that their data is deleted? | **Yes** |
| How can users request deletion? | In-app (Help & Support) **and** email `support@lanecart.in` |
| Is this app primarily directed at children under 13? | **No** |
| Does your app sell user data? | **No** |
| Account creation methods | **Username and password** (mobile number + password) |

---

## 2) Data types to DECLARE (check these)

### Personal info
- [x] **Name** — collected, shared with vendors/delivery for orders, **not** sold  
  - Purpose: App functionality, Account management  
  - Optional for guest browse; needed when creating account / ordering
- [x] **Email address** — collected if user enters it, **not** shared with vendors  
  - Purpose: Account management  
  - Optional
- [x] **Phone number** — collected, shared with vendors/delivery  
  - Purpose: App functionality, Account management  
  - Required for placing orders
- [x] **User IDs** — account / server ids when signed in  
  - Purpose: Account management  
  - Not shared externally beyond your backend

### Financial info
- [x] **Purchase history** — orders  
  - Shared with vendors/delivery only as needed to fulfil  
  - Purpose: App functionality
- [x] **Other financial info** — payment method (COD / UPI), UPI txn reference if any  
  - **Do not** declare card numbers / UPI PIN (not collected)  
  - Purpose: App functionality, Fraud prevention

### Photos and videos
- [x] **Photos** — enquiry images (camera / gallery)  
  - Shared with admin / ops (and related fulfilment as needed)  
  - Purpose: App functionality  
  - Optional (only when user submits enquiry with photo)

### App activity
- [x] **App interactions** — cart, wishlist, recently viewed  
  - Not shared with other users  
  - Purpose: App functionality
- [x] **Other user-generated content** — enquiries, support messages, order notes  
  - Shared with vendors/admin as needed  
  - Purpose: App functionality, Customer support

### Device or other IDs
- [x] **Device or other IDs** — anonymous `deviceId` for guest cart / wishlist  
  - Not used for ads  
  - Purpose: App functionality  

### Location — READ CAREFULLY
- [x] **Physical address** — saved delivery addresses (street, city, pincode)  
  - Shared with vendors / delivery partners  
  - Purpose: App functionality, Delivery
- [ ] **Approximate location (device GPS)** — **DO NOT CHECK**
- [ ] **Precise location** — **DO NOT CHECK**

Customer app has **no GPS permission**. Market (e.g. Aminabad) is selected as text.

### Passwords
- Play may list under Account info / Security: passwords are collected and stored **hashed on server**.  
  - Not shared  
  - Purpose: Account management

---

## 3) Data types to LEAVE UNCHECKED

Do **not** declare:
- Contacts, SMS, Calendar
- Precise / approximate **device** location (GPS)
- Payment card numbers, bank account, UPI PIN
- Crash logs / Diagnostics (no Crashlytics yet)
- Advertising ID / analytics SDK data
- Health, fitness, web browsing history

---

## 4) Per-type handling (same for each declared type)

| Setting | Answer |
|---------|--------|
| Collected | Yes |
| Shared | As in section 2 (vendors / delivery / hosting only where noted) |
| Ephemeral (processed only in memory) | **No** (stored to provide the service) |
| Required / optional | Match section 2 |
| Encrypted in transit | **Yes** (production HTTPS) |
| Users can request deletion | **Yes** |

---

## 5) Data sharing summary (wording)

> We share limited order-related information (name, phone, delivery address, order details, and enquiry photos when relevant) with vendors and delivery partners to fulfil orders. We use hosting / database service providers to run the app. We do **not** sell personal data and we do **not** use advertising or analytics SDKs in the current build.

---

## 6) After you finish the form

1. Link Privacy Policy URL in Play Console: `https://api.lanecart.app/privacy`
2. Save / submit Data safety
3. Tick done in your release checklist

---

## 7) Problem #14 — Permissions (Play Console justification)

The customer app manifest declares only:

| Permission | Why | When used |
|------------|-----|-----------|
| `INTERNET` | Load catalog, account, orders | Always (core app) |
| `CAMERA` | Take enquiry photo | Only when user taps Camera on enquiry screen |
| `READ_MEDIA_IMAGES` | Pick enquiry photo from gallery | Only when user taps Gallery on enquiry screen |
| `READ_EXTERNAL_STORAGE` (≤ API 32) | Gallery on older Android | Same as gallery pick |

**Not declared:** GPS, contacts, microphone, SMS, notifications.

In Play Console → **App content** → **Sensitive app permissions** (if prompted):

- Camera / photos: used for **optional product enquiry images only**, not profile or ads.
- Link Privacy Policy: `https://api.lanecart.app/privacy` (sections on Photos and Device Permissions).

---

## Status of problem #11

| Part | Status |
|------|--------|
| Accurate answers for Customers listing | **Ready** (this file) |
| Privacy URL for the form | **Ready** (`/privacy` on Customers Backend) |
| You clicking Submit in Play Console | **You do this once** when the Play listing exists |

Until Play Console submission, the **repo side of #11 is complete**.
