# 08 — Frontend Applications Architecture

> **Focus**: Comprehensive guide to all 4 client applications: Next.js 14 Web Admin, Customer Flutter App, Vendor Flutter App, and Delivery Flutter App. Covers directory structure, state management, networking clients, hardware integrations, and UI design patterns.

---

## 1. Ecosystem Client Topology

```
Frontend Clients
├── 1. Admin Web Portal (admin/)
│   └── Next.js 14 App Router, React 18, Tailwind CSS, Lucide Icons
├── 2. Customer Mobile App (locolo_customers/)
│   └── Flutter 3.x, Dart 3.x, Reactive ChangeNotifier Stores, Lucknow Heritage Theme
├── 3. Vendor Mobile App (locolo_vendors/)
│   └── Flutter 3.x, Dart 3.x, Sizing Matrix Editor, Multi-part Photo Uploader
└── 4. Delivery Partner App (locolo_delivery/)
    └── Flutter 3.x, Dart 3.x, Geolocator GPS Stamping, Camera Proof Uploader
```

---

## 2. Next.js 14 Admin Web Portal (`admin/`)

### 2.1 Technology Stack & Structure
- **Framework**: Next.js 14 using the **App Router** (`app/`).
- **Styling**: Tailwind CSS with custom scrollbars, dark mode accents, and badges.
- **Icons**: `lucide-react` for clean, professional operational iconography.

### 2.2 Networking & Storage Layer (`admin/lib/api.js`)
- Uses pure native `fetch` abstractions wrapped with Bearer token injection.
- **Token Keys**:
  - Primary: `lane_cart_admin_token`
  - User: `lane_cart_admin_user`
  - Automatically migrates legacy keys (`locolo_admin_token`, `locolo_admin_user`) on initial load.
- **Media URL Resolution**:
  - `resolveMediaUrl(path)` prepends `NEXT_PUBLIC_API_URL` or defaults to `http://localhost:9100`.

### 2.3 Key UI Components
- **`AdminSidebar.js`**: Unified navigation menu organizing the 26 admin routes into intuitive sections (Overview, Fulfillment, Catalog, Fleet, Settings).
- **`AdminHeader.js`**: Displays logged-in admin email, quick links, and logout button.
- **`adminAutoRefresh.js`**: Background polling helper used by high-velocity dispatch pages (`cart-orders`, `delivery-orders`, `returns`) to refresh data every 10–15 seconds without user intervention.

---

## 3. Customer Flutter Mobile App (`locolo_customers/`)

### 3.1 Project Structure
```
locolo_customers/lib/
├── core/
│   ├── api/                    # ApiClient, ApiConfig, endpoints, error interceptors
│   ├── auth/                   # CustomerAccount auth service & token manager
│   ├── brand/                  # App logo, Lucknow heritage vectors, assets
│   ├── cart/                   # CartStore (ChangeNotifier reactive state)
│   ├── wishlist/               # WishlistStore
│   ├── enquiry/                # EnquiryStore & EnquiryOrderStore
│   ├── orders/                 # LocalOrderStore (CartOrder customer tracking)
│   ├── price_request/          # PriceRequestStore (Bargaining state & timers)
│   ├── profile/                # ProfileStore & AddressStore
│   ├── recent/                 # RecentViewStore
│   ├── l10n/                   # LocaleController (English & Hindi)
│   ├── theme/                  # Lucknow heritage theme (Burgundy, Gold, Cream)
│   └── widgets/                # Common buttons, cards, modals, image loaders
├── features/
│   ├── home/                   # Main feed, market selector, hero banners
│   ├── explore/                # Search bar, category grid, filter sheet
│   ├── product/                # Detail page, bargain slider, size selector
│   ├── cart/                   # Cart list, dynamic quote summary, checkout sheet
│   ├── enquiry/                # "Find for Me" photo upload & submission
│   ├── profile/                # Address manager, order history, language toggle
│   └── splash/                 # Device ID initialization & boot sequence
└── main.dart                   # Application bootstrap & store registration
```

### 3.2 Reactive State Architecture (No Heavy Frameworks)
The Customer app relies on standard Flutter `ChangeNotifier` singletons combined with `ListenableBuilder`:
- **CartStore**: Manages local cart cache, synchronizes with `Backend/Customers Backend/src/controllers/cart.controller.js`, and recalculates totals.
- **PriceRequestStore**: Tracks current bid state per product, active attempt count (1/3, 2/3, 3/3), and 24-hour lock expiry countdown.
- **WishlistStore**: Immediate optimistic UI toggling with background server sync.
- **LocaleController**: Switches between English and Hindi (`hi`) strings seamlessly.

### 3.3 Visual & Theme System
Inspired by traditional Awadhi royal heritage:
- **Primary Color**: Deep Royal Burgundy (`#6B1D2F` / `#800020`)
- **Accent Color**: Heritage Antique Gold (`#D4AF37`)
- **Background & Cards**: Warm Cream & Soft Ivory (`#FFFDF9` / `#F8F6F0`)
- **Typography**: Elegant serif headings paired with clean sans-serif body copy.

---

## 4. Vendor Flutter Mobile App (`locolo_vendors/`)

### 4.1 Project Structure
```
locolo_vendors/lib/
├── core/
│   ├── network/                # ApiService, JWT header interceptor, error handler
│   ├── session/                # VendorSession (Token persistence & auto-login)
│   ├── theme/                  # Vendor shop theme (Emerald Green & Warm Gold)
│   └── l10n/                   # Multi-language vendor localization
├── features/
│   ├── auth/                   # Shopkeeper login, registration with photo uploads
│   ├── dashboard/              # Daily sales, units sold, 10-unit unlock meter
│   ├── home/                   # Quick actions, store online/offline switch
│   ├── inventory/              # Product list, add/edit product, sizing matrix
│   ├── orders/                 # Customer cart orders, packing & dispatch tabs
│   ├── profile/                # Shop details, subscription upgrade, UPI QR
│   └── splash/                 # Session check & routing
└── main.dart                   # Vendor bootstrap
```

### 4.2 Key Vendor Features & Code Details
1. **Sizing Matrix Editor (`InventoryEditScreen`)**:
   - Allows vendors to configure individual stock quantities for sizes: `S`, `M`, `L`, `XL`, `Free Size`.
   - Dynamic total stock calculation before submission.
2. **Multi-Image Multipart Uploader**:
   - Supports selecting up to 4 photos per product using `image_picker`.
   - Packages files as `multipart/form-data` with automatic 5MB file-size validation.
3. **Subscription Meter Banner**:
   - Listens to `vendor.billing` payload.
   - If `unitsSold < 10`, renders progress bar: *"Sold X/10 units on Free Tier"*.
   - If `unitsSold >= 10`, renders urgent action banner: *"10-unit milestone reached! Subscribe now to receive new orders"*.

---

## 5. Delivery Partner Flutter App (`locolo_delivery/`)

### 5.1 Project Structure
```
locolo_delivery/lib/
├── core/
│   ├── network/                # ApiClient, 30-day JWT session manager
│   ├── session/                # PartnerProfileStore (Rider profile & online state)
│   ├── theme/                  # Rider theme (High-contrast Indigo & Electric Amber)
│   └── utils/                  # Coordinate formatters, currency helpers
├── features/
│   ├── auth/                   # Rider onboarding, vehicle details, UPI QR upload
│   ├── home/                   # Online toggle, open broadcast orders radar
│   ├── orders/                 # Active deliveries, vendor pickup, door proof
│   ├── earnings/               # Daily cash collected, settlements, promo credits
│   ├── profile/                # KYC status, vehicle info, bank UPI details
│   └── splash/                 # Rider bootstrap
└── main.dart                   # Delivery app bootstrap
```

### 5.2 Critical Hardware Integrations
1. **Real-Time GPS Coordinate Stamping (`geolocator`)**:
   - Used when marking orders as delivered:
     ```dart
     Position position = await Geolocator.getCurrentPosition(
       desiredAccuracy: LocationAccuracy.high
     );
     // Injected into PATCH /api/riders/cart-orders/:id/delivered
     ```
2. **Camera Proof Capture (`image_picker`)**:
   - Mandatory photo capture at customer doorstep (`ImageSource.camera`).
   - Rider cannot complete delivery without snapping package at door.
3. **Dynamic UPI QR Renderer**:
   - Renders QR code on screen from dynamic payload returned by `/door-payment` for instant customer scanning.
4. **Google Maps Navigation (`MapsLauncher`)**:
   - Uses `MapsLauncher.open(address: ...)` in `locolo_delivery/lib/core/utils/maps_launcher.dart` supporting Android intent navigation (`google.navigation:q=`), universal Google Maps URL schemes (`https://www.google.com/maps/dir/?api=1`), and geo URIs with URL encoding and sanitize normalization.

