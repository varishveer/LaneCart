# Lane Cart (Locolo) — Master System Documentation & AI Knowledge Index

> **Primary Audience**: AI Coding Assistants, LLMs, and Core Engineers  
> **Purpose**: This repository documentation provides a complete, exhaustive, and single-source-of-truth reference for the Lane Cart (Locolo) hyperlocal e-commerce platform. **AI assistants should read these documents first instead of crawling dozens of code files repeatedly.**

---

## 1. Executive Summary & Ecosystem Overview

**Lane Cart** (internally and formerly referred to as **Locolo**) is a full-stack, hyperlocal multi-vendor marketplace ecosystem designed to bring traditional, offline heritage markets of Lucknow (such as **Aminabad**, **Chowk**, **Hazratganj**, etc.) online.

The ecosystem connects four distinct stakeholder groups:
1. **Shoppers / Customers**: Browse local markets and authentic street vendors, bargain prices using an interactive slider, add to cart, checkout with COD or UPI, track live delivery status, request returns within 30 minutes, leave verified reviews, or submit "Find for Me" product hunt enquiries.
2. **Shopkeepers / Vendors**: Onboard and get verified, manage inventory (with multiple photos, sizing matrix, and bargaining thresholds), receive real-time order alerts, pack and dispatch orders to riders, upgrade subscription tiers with UPI QR verification, and monitor daily sales.
3. **Delivery Partners / Riders**: Register with vehicle & KYC documentation, toggle live online availability, receive real-time order broadcast offers, navigate to shops for pickup, deliver to customer doors with mandatory geo-tagged photo proof, collect cash or online door payment, and track daily earnings/settlements.
4. **Platform Administrators**: Central Next.js control center to review and approve vendors/riders, inspect passwords via secure AES reveal, oversee subscription UPI payments, manage global categories and markets, supervise order dispatches, manage platform fees and coupons, and resolve support/returns.

---

## 2. Platform Architecture Map

```mermaid
flowchart TB
    subgraph Clients["Frontend Clients"]
        CustApp["Customer App\n(Flutter Mobile)\nlocolo_customers"]
        VendApp["Vendor App\n(Flutter Mobile)\nlocolo_vendors"]
        RiderApp["Delivery Partner App\n(Flutter Mobile)\nlocolo_delivery"]
        AdminWeb["Admin Dashboard\n(Next.js Web)\nadmin (Port 3000)"]
    end

    subgraph API["Unified Express API Engine (Port 9100)"]
        Router["Express Router & Middleware\n(CORS, Helmet, RateLimit, Auth, Uploads)"]
        
        subgraph SubModules["Mounted Route Trees"]
            VendAPI["Vendor API\n(/api/auth, /api/vendors, /api/coupons)"]
            CustAPI["Customer API\n(/api/customers/*)"]
            RiderAPI["Rider API\n(/api/riders/*)"]
            AdminAPI["Admin Unified API\n(/api/admin/*)"]
            PublicAPI["Public Metadata\n(/api/categories, /api/markets, /health)"]
        end
    end

    subgraph Storage["Data & Storage Layer"]
        MongoDB[("MongoDB (locolo db)\n27 Mongoose Models (19 Core + 8 Customer)")]
        UploadsFS["Local File System Storage\n(/uploads, /uploads/delivery-proofs, etc.)"]
    end

    CustApp -->|HTTP/REST| CustAPI
    CustApp -->|Public| PublicAPI
    VendApp -->|HTTP/REST| VendAPI
    VendApp -->|Public| PublicAPI
    RiderApp -->|HTTP/REST| RiderAPI
    AdminWeb -->|HTTP/REST Bearer| AdminAPI
    AdminWeb -->|Public/Health| PublicAPI

    Router --> SubModules
    SubModules --> MongoDB
    SubModules --> UploadsFS
```

---

## 3. Repository Directory Structure

```
Locolo App/
├── Backend/                         # Unified Node.js API (Port 9100)
│   ├── Customers Backend/           # Nested Customer submodule (routes, controllers, models, services)
│   ├── Delivery Backend/            # Nested Delivery submodule (routes, controllers, models, services)
│   ├── src/                         # Host Express application & Vendor services
│   │   ├── config/                  # DB connection, environment variables
│   │   ├── controllers/             # Express controllers (Vendor, Admin, Inventory, Orders)
│   │   ├── middleware/              # Auth (JWT), Multer uploads, Error handling
│   │   ├── models/                  # Canonical Mongoose schemas (Vendor, Product, CartOrder, etc.)
│   │   ├── routes/                  # Express route definitions
│   │   ├── services/                # Business logic (Billing, Catalog, Orders, Subscriptions)
│   │   ├── utils/                   # Password vault, seeders, helpers
│   │   └── server.js                # Unified server entry point (Port 9100)
│   ├── uploads/                     # Uploaded images (shop photos, products, payment QRs)
│   ├── package.json
│   └── .env                         # Master environment file
├── admin/                           # Admin Control Web Application (Next.js 14)
│   ├── app/                         # App Router (26 distinct management pages)
│   │   ├── vendors/                 # Vendor approvals & detail view
│   │   ├── subscriptions/           # Subscription UPI verification
│   │   ├── cart-orders/             # Customer order fulfillment
│   │   ├── riders/                  # Delivery fleet & settlements
│   │   ├── categories/              # Global catalog categories
│   │   ├── markets/                 # Lucknow heritage markets
│   │   ├── coupons/                 # Coupon codes management
│   │   ├── returns/                 # Return & exchange requests
│   │   └── dashboard/               # Metrics and analytics
│   ├── components/                  # Admin UI components
│   ├── lib/                         # API fetcher (api.js), navigation helpers
│   └── package.json
├── locolo_customers/                # Flutter Mobile App for Customers
│   ├── lib/
│   │   ├── core/                    # API clients, stores (Cart, Wishlist, Orders, Profile), theme
│   │   ├── features/                # UI screens: home, explore, cart, enquiry, profile, splash
│   │   └── main.dart                # App bootstrap & store initialization
│   └── pubspec.yaml
├── locolo_vendors/                  # Flutter Mobile App for Vendors
│   ├── lib/
│   │   ├── core/                    # Network client, theme, navigation, l10n
│   │   ├── features/                # auth, dashboard, home, inventory, orders, profile, splash
│   │   └── main.dart                # Vendor app bootstrap
│   └── pubspec.yaml
├── locolo_delivery/                 # Flutter Mobile App for Riders
│   ├── lib/
│   │   ├── core/                    # Network client, session, brand, theme
│   │   ├── features/                # auth, home, orders, earnings, profile, splash
│   │   └── main.dart                # Delivery partner bootstrap
│   └── pubspec.yaml
├── docs/                            # Legacy play store data safety & legal docs
└── newDocumentation/                 # ⭐ Complete System AI & Developer Documentation (THIS DIRECTORY)
```

---

## 4. Documentation Index & Navigation Guide

Each file in `newDocumentation/` covers an essential pillar of the codebase in comprehensive detail:

| Document | File Link | Focus & Content |
| :--- | :--- | :--- |
| **00. Master Index** | [`README.md`](file:///c:/Users/varis/Downloads/LANECART%20new%20code/Locolo%20App/newDocumentation/README.md) | Platform overview, component topology, AI lookup guidelines. |
| **01. Architecture & Tech Stack** | [`01_ARCHITECTURE_AND_TECH_STACK.md`](file:///c:/Users/varis/Downloads/LANECART%20new%20code/Locolo%20App/newDocumentation/01_ARCHITECTURE_AND_TECH_STACK.md) | Unified Node.js API engine, Mongoose single-instance resolution, Next.js Admin, Flutter app foundations, media serving pipeline. |
| **02. Database Schemas & Models** | [`02_DATABASE_SCHEMA_AND_MODELS.md`](file:///c:/Users/varis/Downloads/LANECART%20new%20code/Locolo%20App/newDocumentation/02_DATABASE_SCHEMA_AND_MODELS.md) | Full schemas for all 19 Mongoose models, fields, enums, indexes, JSON serializers, and relationships. |
| **03. Complete API Reference** | [`03_COMPLETE_API_REFERENCE.md`](file:///c:/Users/varis/Downloads/LANECART%20new%20code/Locolo%20App/newDocumentation/03_COMPLETE_API_REFERENCE.md) | Exhaustive REST API dictionary (Vendor, Customer, Rider, Admin, Public endpoints), request/response schemas, status codes. |
| **04. Vendor Lifecycle Flow** | [`04_FLOW_VENDOR_LIFECYCLE.md`](file:///c:/Users/varis/Downloads/LANECART%20new%20code/Locolo%20App/newDocumentation/04_FLOW_VENDOR_LIFECYCLE.md) | Registration, encrypted password vault, admin review, inventory & sizing matrix, 10-unit sales unlock, subscription tiers, UPI QR verification, order fulfillment. |
| **05. Customer Journey Flow** | [`05_FLOW_CUSTOMER_JOURNEY.md`](file:///c:/Users/varis/Downloads/LANECART%20new%20code/Locolo%20App/newDocumentation/05_FLOW_CUSTOMER_JOURNEY.md) | Device ID onboarding, market & category sync, smart search, price bargaining slider, cart & checkout, dynamic fee quoting, returns within 30 mins, verified reviews. |
| **06. Delivery Partner & Rider Ops**| [`06_FLOW_DELIVERY_AND_RIDER_OPS.md`](file:///c:/Users/varis/Downloads/LANECART%20new%20code/Locolo%20App/newDocumentation/06_FLOW_DELIVERY_AND_RIDER_OPS.md) | Rider KYC & registration, online/offline switch, open offer broadcast engine, vendor pickup, proof-of-delivery photo with geo-coords, door payment collection, daily earnings. |
| **07. Admin Operations & Playbook** | [`07_FLOW_ADMIN_OPERATIONS_AND_PLAYBOOK.md`](file:///c:/Users/varis/Downloads/LANECART%20new%20code/Locolo%20App/newDocumentation/07_FLOW_ADMIN_OPERATIONS_AND_PLAYBOOK.md) | Administrator control center, manual order dispatch, subscription approvals, password resets, review moderation, market & category configurations. |
| **08. Frontend Apps Architecture** | [`08_FRONTEND_APPS_ARCHITECTURE.md`](file:///c:/Users/varis/Downloads/LANECART%20new%20code/Locolo%20App/newDocumentation/08_FRONTEND_APPS_ARCHITECTURE.md) | Deep dive into Next.js Admin app, Customer Flutter app, Vendor Flutter app, and Delivery Flutter app state management and UI patterns. |
| **09. Setup, Config & Troubleshooting** | [`09_CONFIGURATION_DEPLOYMENT_AND_MAINTENANCE.md`](file:///c:/Users/varis/Downloads/LANECART%20new%20code/Locolo%20App/newDocumentation/09_CONFIGURATION_DEPLOYMENT_AND_MAINTENANCE.md) | Environment configuration (.env), local development commands, database seeding, known gotchas, production deployment recommendations. |
| **10. Address Google Maps Navigation Plan** | [`PLAN_CLICKABLE_CUSTOMER_ADDRESS_GOOGLE_MAPS.md`](file:///c:/Users/varis/Downloads/LANECART%20new%20code/Locolo%20App/newDocumentation/PLAN_CLICKABLE_CUSTOMER_ADDRESS_GOOGLE_MAPS.md) | Actionable plan to display customer address as text that opens Google Maps on click/tap in Admin and Delivery apps. |

---

## 5. How an AI Assistant Should Use These Docs

When working on this repository, follow these rules:
1. **Never guess API endpoints or model fields**: Refer directly to `03_COMPLETE_API_REFERENCE.md` and `02_DATABASE_SCHEMA_AND_MODELS.md`.
2. **Understand cross-service side effects**: For example, an order placed in `locolo_customers` creates a `CartOrder` in MongoDB. When the vendor marks it `out_for_delivery` in `locolo_vendors`, it sets `deliveryOfferOpen = true` and broadcasts an offer to `locolo_delivery`. See `04_FLOW_VENDOR_LIFECYCLE.md` and `06_FLOW_DELIVERY_AND_RIDER_OPS.md`.
3. **Respect monetization & catalog constraints**: Vendors on the `basic` plan have a 25-product limit. Vendors selling $\ge 10$ units are required to subscribe before receiving new orders. See `04_FLOW_VENDOR_LIFECYCLE.md`.
4. **Preserve single Mongoose instance pattern**: Notice how `Backend/src/server.js` intercepts `require('mongoose')` to ensure shared models across nested directories. See `01_ARCHITECTURE_AND_TECH_STACK.md`.
