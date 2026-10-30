/**
 * Seeds ~20 demo records for admin UI pages (vendors, riders, customers,
 * cart orders, money, subscriptions, support, etc.).
 *
 * Usage:
 *   npm run seed:demo          — wipe business data + insert demo pack
 *   npm run seed:demo:clear    — remove demo/business data only (keep admin)
 *
 * Env:
 *   SEED_DEMO_MODE=clear       — clear without inserting
 */
require('dotenv').config();

const bcrypt = require('bcryptjs');
const mongoose = require('mongoose');
const { connectDb, disconnectDb } = require('../config/db');
const { ensureAdmin } = require('./ensureAdmin');

const Vendor = require('../models/Vendor');
const ProductCategory = require('../models/ProductCategory');
const Product = require('../models/Product');
const SubscriptionChangeRequest = require('../models/SubscriptionChangeRequest');
const CartOrder = require('../models/CartOrder');
const Rider = require('../models/Rider');
const ReturnRequest = require('../models/ReturnRequest');
const Enquiry = require('../models/Enquiry');
const PriceRequest = require('../models/PriceRequest');

const COUNT = 20;
const DEMO_PASSWORD = 'Demo@12345';
const CLEAR_ONLY =
  process.env.SEED_DEMO_MODE === 'clear' ||
  process.argv.includes('--clear');
const MARKETS = ['Aminabad', 'Hazratganj', 'Chowk', 'Alambagh', 'Gomti Nagar'];
const CATEGORIES = ['Chikan', 'Perfumes', 'Jewellery', 'Clothes', 'Home decor'];
const PRODUCT_NAMES = [
  'Lucknowi Kurta',
  'Attar Bottle',
  'Silver Jhumka',
  'Chikan Saree',
  'Wooden Tray',
  'Cotton Dupatta',
  'Itar Set',
  'Brass Diya',
  'Embroidered Stole',
  'Handcraft Box',
];
const FIRST_NAMES = [
  'Aarav',
  'Diya',
  'Kabir',
  'Anaya',
  'Rohan',
  'Isha',
  'Vivaan',
  'Meera',
  'Arjun',
  'Sara',
  'Dev',
  'Nisha',
  'Yash',
  'Pooja',
  'Kunal',
  'Riya',
  'Aman',
  'Sneha',
  'Harsh',
  'Neha',
];
const LAST_NAMES = [
  'Sharma',
  'Verma',
  'Singh',
  'Khan',
  'Gupta',
  'Yadav',
  'Ali',
  'Patel',
  'Mishra',
  'Ansari',
];
const SHOP_PREFIXES = [
  'Heritage',
  'Royal',
  'Classic',
  'Lucknow',
  'Aminabad',
  'Nawab',
  'Craft',
  'Pearl',
  'Silk',
  'Bazaar',
];
const SHOP_SUFFIXES = [
  'House',
  'Emporium',
  'Store',
  'Studio',
  'Corner',
  'Mart',
  'Gallery',
  'Works',
  'Hub',
  'Point',
];

function col(name) {
  return mongoose.connection.collection(name);
}

function pad(n, width = 2) {
  return String(n).padStart(width, '0');
}

function daysAgo(n) {
  const d = new Date();
  d.setDate(d.getDate() - n);
  d.setHours(10 + (Math.abs(n) % 8), (Math.abs(n) * 7) % 60, 0, 0);
  return d;
}

function monthsAgo(months, dayOffset = 0) {
  const d = new Date();
  d.setMonth(d.getMonth() - months);
  d.setDate(1 + (dayOffset % 25));
  d.setHours(11, 30, 0, 0);
  return d;
}

function pick(list, i) {
  return list[i % list.length];
}

function money(min, max, i) {
  return min + ((i * 137) % (max - min + 1));
}

function oid() {
  return new mongoose.Types.ObjectId();
}

/** Wipe all business/demo collections. Keeps Admin login user. */
async function wipeAllBusinessData() {
  const collections = [
    'vendors',
    'products',
    'productcategories',
    'subscriptionchangerequests',
    'cartorders',
    'orders',
    'riders',
    'ridersettlements',
    'riderpasswordresetrequests',
    'customeraccounts',
    'customerprofiles',
    'passwordresetrequests',
    'upipaymentrequests',
    'enquiries',
    'enquiryorders',
    'supportmessages',
    'returnrequests',
    'pricerequests',
    'checkoutchargerules',
    'customeraddresses',
    'wishlists',
    'carts',
    'recentviews',
  ];

  for (const name of collections) {
    try {
      const result = await col(name).deleteMany({});
      console.log(`  cleared ${name}: ${result.deletedCount}`);
    } catch (err) {
      console.warn(`  skip ${name}: ${err.message}`);
    }
  }
}

async function seedVendors(passwordHash) {
  const docs = [];
  for (let i = 1; i <= COUNT; i += 1) {
    const status =
      i <= 12 ? 'active' : i <= 16 ? 'pending' : i <= 18 ? 'suspended' : 'rejected';
    const plan = pick(['basic', 'standard', 'gold'], i);
    const createdAt = daysAgo(COUNT - i + 3);
    docs.push({
      shopId: `DEMO${pad(i)}`,
      shopName: `${pick(SHOP_PREFIXES, i)} ${pick(SHOP_SUFFIXES, i + 3)}`,
      ownerName: `${pick(FIRST_NAMES, i)} ${pick(LAST_NAMES, i + 2)}`,
      mobile: `98000${pad(i, 5)}`,
      category: pick(CATEGORIES, i),
      market: pick(MARKETS, i),
      location: `Shop ${10 + i}, ${pick(MARKETS, i)}`,
      description: 'DEMO_SEED vendor for admin UI testing.',
      subscriptionPlan: plan,
      billingMode: status === 'active' && i % 3 === 0 ? 'subscription' : 'free',
      subscriptionActive: status === 'active' && i % 3 === 0,
      subscriptionActivatedAt:
        status === 'active' && i % 3 === 0 ? daysAgo(20) : null,
      subscriptionExpiresAt:
        status === 'active' && i % 3 === 0 ? daysAgo(-25) : null,
      // Keep free-mode demo shops customer-visible (under unlock threshold).
      unitsSold:
        status === 'active' && i % 3 === 0 ? money(20, 80, i) : money(1, 8, i),
      completedOrdersCount:
        status === 'active' && i % 3 === 0 ? money(10, 40, i) : money(1, 6, i),
      billingModeForcedFree:
        status === 'active' && i % 3 !== 0 ? true : false,
      passwordHash,
      status,
      rejectionReason: status === 'rejected' ? 'Incomplete shop documents' : null,
      approvedAt: status === 'active' || status === 'suspended' ? createdAt : null,
      createdAt,
      updatedAt: createdAt,
    });
  }
  return Vendor.insertMany(docs, { ordered: true });
}

async function seedCatalog(vendors) {
  const categories = [];
  for (const vendor of vendors) {
    for (let c = 0; c < 2; c += 1) {
      categories.push({
        vendorId: vendor._id,
        name: pick(CATEGORIES, vendors.indexOf(vendor) + c),
        isActive: true,
        sortOrder: c,
      });
    }
  }
  const savedCategories = await ProductCategory.insertMany(categories);
  const catsByVendor = new Map();
  for (const cat of savedCategories) {
    const key = String(cat.vendorId);
    if (!catsByVendor.has(key)) catsByVendor.set(key, []);
    catsByVendor.get(key).push(cat);
  }

  const products = [];
  let productIndex = 0;
  for (const vendor of vendors) {
    const cats = catsByVendor.get(String(vendor._id)) || [];
    for (let p = 0; p < 2; p += 1) {
      productIndex += 1;
      const cat = cats[p % cats.length];
      const price = money(299, 2499, productIndex);
      products.push({
        vendorId: vendor._id,
        categoryId: cat._id,
        categoryName: cat.name,
        name: `${pick(PRODUCT_NAMES, productIndex)} ${pad(productIndex)}`,
        price,
        minPrice: Math.max(99, price - 200),
        maxPrice: price + 150,
        description: 'DEMO_SEED product',
        details: 'Handcrafted demo item for Lane Cart admin previews.',
        stockLeft: money(3, 40, productIndex),
        unitsSold: money(5, 220, productIndex),
        inStock: true,
        isActive: true,
      });
    }
  }
  return Product.insertMany(products);
}

async function seedSubscriptions(vendors) {
  const docs = [];
  for (let i = 0; i < COUNT; i += 1) {
    const vendor = vendors[i % vendors.length];
    const requestedPlan = pick(['standard', 'gold', 'basic'], i);
    const currentPlan = vendor.subscriptionPlan || 'basic';
    const amount =
      requestedPlan === 'gold' ? 999 : requestedPlan === 'standard' ? 499 : 199;
    const status = i < 8 ? 'pending' : i < 15 ? 'approved' : 'rejected';
    const createdAt = daysAgo(i + 1);
    docs.push({
      vendorId: vendor._id,
      currentPlan,
      requestedPlan,
      amount,
      currency: 'INR',
      upiId: 'uzaifrocks27-1@oksbi',
      payeeName: 'UZAIF Khan',
      paymentUtr:
        status === 'pending' && i % 3 === 0
          ? null
          : `DEMOUTR${pad(i + 1, 4)}${money(1000, 9999, i)}`,
      utrSubmittedAt: status === 'pending' && i % 3 === 0 ? null : createdAt,
      paymentNote: 'DEMO_SEED subscription',
      qrPayload: `upi://pay?pa=uzaifrocks27-1@oksbi&pn=Lane%20Cart&am=${amount}`,
      status,
      rejectionReason:
        status === 'rejected' ? 'UTR could not be verified' : null,
      reviewedAt: status === 'pending' ? null : daysAgo(i),
      createdAt,
      updatedAt: createdAt,
    });
  }
  return SubscriptionChangeRequest.insertMany(docs);
}

async function seedRiders(passwordHash) {
  const docs = [];
  for (let i = 1; i <= COUNT; i += 1) {
    // Keep a large pending queue for Rider → New registrations page.
    const status =
      i <= 6 ? 'active' : i <= 16 ? 'pending' : i <= 18 ? 'suspended' : 'rejected';
    const createdAt = daysAgo(COUNT - i + 2);
    docs.push({
      fullName: `${pick(FIRST_NAMES, i + 4)} ${pick(LAST_NAMES, i + 1)}`,
      phone: `90000${pad(i, 5)}`,
      email: `demo.rider${pad(i)}@lanecart.in`,
      city: pick(['Lucknow', 'Aminabad', 'Hazratganj', 'Alambagh'], i),
      aadhaar: `1234${pad(i, 8)}`,
      pan: `ABCDE${pad(i, 4)}F`,
      vehicleType: pick(['Bike', 'Scooter', 'EV'], i),
      vehicleNumber: `UP32 DEMO ${pad(i)}`,
      vehicleModel: pick(['Activa', 'Splendor', 'Pulsar'], i),
      vehicleColor: pick(['Black', 'Blue', 'Red'], i),
      licence: `DL-DEMO-${pad(i, 4)}`,
      rcStatus: 'Active',
      insurance: 'Active',
      accountHolder: `${pick(FIRST_NAMES, i + 4)} ${pick(LAST_NAMES, i + 1)}`,
      bankName: pick(['SBI', 'HDFC', 'ICICI', 'PNB'], i),
      accountNumber: `10020030${pad(i, 4)}`,
      ifsc: pick(['SBIN0001234', 'HDFC0001234', 'ICIC0001234'], i),
      upiId: `demorider${pad(i)}@upi`,
      payoutMode: 'Daily settlement',
      passwordHash,
      status,
      rejectionReason:
        status === 'rejected' ? 'Vehicle papers incomplete' : null,
      approvedAt: status === 'active' || status === 'suspended' ? createdAt : null,
      isOnline: status === 'active' && i % 2 === 0,
      lastOnlineAt: status === 'active' ? daysAgo(0) : null,
      createdAt,
      updatedAt: createdAt,
    });
  }
  return Rider.insertMany(docs);
}

async function seedCustomers(passwordHash) {
  const now = new Date();
  const docs = [];
  for (let i = 1; i <= COUNT; i += 1) {
    const createdAt = daysAgo(i + 1);
    docs.push({
      _id: oid(),
      mobile: `91000${pad(i, 5)}`,
      email: `demo.customer${pad(i)}@lanecart.in`,
      passwordHash,
      name: `${pick(FIRST_NAMES, i + 7)} ${pick(LAST_NAMES, i)}`,
      passwordRevision: 1,
      createdAt,
      updatedAt: createdAt,
    });
  }
  await col('customeraccounts').insertMany(docs);
  return docs;
}

async function seedCartOrders(vendors, products, riders, customers) {
  const statuses = [
    'placed',
    'confirming',
    'out_for_delivery',
    'out_for_delivery',
    'out_for_delivery',
    'delivered',
    'delivered',
    'delivered',
    'cancelled',
    'confirming',
  ];
  const docs = [];
  const activeRiders = riders.filter((r) => r.status === 'active');

  for (let i = 1; i <= COUNT; i += 1) {
    const vendor = vendors[(i - 1) % vendors.length];
    const product =
      products.find((row) => String(row.vendorId) === String(vendor._id)) ||
      products[(i - 1) % products.length];
    const customer = customers[(i - 1) % customers.length];
    const status = pick(statuses, i);
    const paymentMethod = i % 2 === 0 ? 'upi' : 'cod';
    const paymentStatus =
      paymentMethod === 'cod'
        ? 'cod'
        : status === 'cancelled'
          ? 'failed'
          : i % 5 === 0
            ? 'pending'
            : 'paid';
    const qty = 1 + (i % 3);
    const price = product.price || money(299, 1499, i);
    const lineTotal = price * qty;
    const platformFee = 20;
    const totalAmount = lineTotal + platformFee;
    const createdAt =
      i <= 8 ? daysAgo(i % 3) : i <= 14 ? monthsAgo(1, i) : monthsAgo(2, i);
    // Leave some out_for_delivery orders unassigned so Open offers has demo rows.
    const assignRider =
      status === 'delivered'
        ? true
        : status === 'out_for_delivery'
          ? i % 2 === 0
          : false;
    const assignedRider =
      assignRider && activeRiders.length
        ? activeRiders[(i - 1) % activeRiders.length]
        : null;

    docs.push({
      orderNumber: `DEMO-${pad(i, 4)}`,
      deviceId: `demo-device-${pad(i)}`,
      customerName: customer.name,
      customerMobile: customer.mobile,
      market: vendor.market || pick(MARKETS, i),
      items: [
        {
          productId: String(product._id),
          vendorId: String(vendor._id),
          shopId: vendor.shopId,
          shopName: vendor.shopName,
          name: product.name,
          category: product.categoryName || vendor.category,
          price,
          quantity: qty,
          imageUrl: '',
          lineTotal,
        },
      ],
      subtotal: lineTotal,
      platformFee,
      otherCharges: 0,
      totalAmount,
      itemCount: qty,
      status,
      paymentMethod,
      paymentStatus,
      paymentDetail:
        paymentMethod === 'upi' ? 'Demo UPI checkout' : 'Cash on delivery',
      paymentTransactionId:
        paymentMethod === 'upi' ? `DEMOUPI${pad(i, 4)}` : '',
      deliveryAddress: `House ${i}, Demo Colony, ${pick(MARKETS, i)}, Lucknow`,
      note: 'DEMO_SEED cart order',
      cancelReason:
        status === 'cancelled' ? 'Customer cancelled demo order' : '',
      statusTimestamps: {
        placedAt: createdAt,
        packingAt:
          status === 'confirming' ||
          status === 'out_for_delivery' ||
          status === 'delivered'
            ? new Date(createdAt.getTime() + 60 * 60 * 1000)
            : null,
        outForDeliveryAt:
          status === 'out_for_delivery' || status === 'delivered'
            ? new Date(createdAt.getTime() + 2 * 60 * 60 * 1000)
            : null,
        deliveredAt:
          status === 'delivered'
            ? new Date(createdAt.getTime() + 4 * 60 * 60 * 1000)
            : null,
        cancelledAt:
          status === 'cancelled'
            ? new Date(createdAt.getTime() + 30 * 60 * 1000)
            : null,
      },
      statusUpdatedBy: {
        role: 'admin',
        id: 'demo',
        name: 'Demo Seed',
        at: createdAt,
      },
      source: 'customer_app',
      deliveryOfferOpen: status === 'out_for_delivery' && !assignedRider,
      assignedRiderId: assignedRider?._id || null,
      assignedRiderName: assignedRider?.fullName || '',
      riderAcceptedAt: assignedRider
        ? new Date(createdAt.getTime() + 2.5 * 60 * 60 * 1000)
        : null,
      riderPickedAt:
        assignedRider &&
        (status === 'out_for_delivery' || status === 'delivered')
          ? new Date(createdAt.getTime() + 3 * 60 * 60 * 1000)
          : null,
      riderEarning: assignedRider ? money(30, 80, i) : 0,
      vendorPhone: vendor.mobile,
      vendorAddress:
        [vendor.market, vendor.location].filter(Boolean).join(' — ') ||
        vendor.market ||
        '',
      doorPayment:
        status === 'delivered'
          ? {
              method: paymentMethod === 'cod' ? 'cash' : 'online',
              collectedAt: new Date(createdAt.getTime() + 4 * 60 * 60 * 1000),
              collectedByRiderId: assignedRider?._id || null,
            }
          : { method: '', collectedAt: null, collectedByRiderId: null },
      vendorDispatches: [
        {
          vendorId: String(vendor._id),
          shopId: vendor.shopId,
          shopName: vendor.shopName,
          lineItemCount: qty,
          subtotalInr: lineTotal,
          status:
            status === 'placed' || status === 'cancelled'
              ? 'pending'
              : i % 2 === 0
                ? 'acknowledged'
                : 'sent',
          sentAt:
            status === 'placed' || status === 'cancelled'
              ? null
              : new Date(createdAt.getTime() + 45 * 60 * 1000),
          channel: 'in_app',
        },
      ],
      createdAt,
      updatedAt: createdAt,
    });
  }
  return CartOrder.insertMany(docs);
}

async function seedUpiPayments(orders, customers) {
  const docs = [];
  for (let i = 1; i <= COUNT; i += 1) {
    const order = orders[(i - 1) % orders.length];
    const customer = customers[(i - 1) % customers.length];
    const createdAt = daysAgo(i % 10);
    docs.push({
      _id: oid(),
      transactionId: `DEMOUPI${pad(i, 4)}`,
      deviceId: `demo-device-${pad(i)}`,
      customerMobile: customer.mobile,
      customerVpa: `demo${pad(i)}@oksbi`,
      merchantVpa: 'uzaifrocks27-1@oksbi',
      merchantName: 'Lane Cart',
      amountInr: order.totalAmount || money(300, 2000, i),
      upiAppId: pick(['gpay', 'phonepe', 'paytm'], i),
      upiAppName: pick(['Google Pay', 'PhonePe', 'Paytm'], i),
      note: 'DEMO_SEED UPI payment',
      status: pick(
        ['opened', 'customer_confirmed', 'paid', 'failed', 'expired'],
        i
      ),
      cartOrderId: order._id,
      createdAt,
      updatedAt: createdAt,
    });
  }
  await col('upipaymentrequests').insertMany(docs);
}

async function seedSettlements(riders) {
  const active = riders.filter((r) => r.status === 'active');
  const docs = [];
  for (let i = 1; i <= COUNT; i += 1) {
    const rider = active[(i - 1) % Math.max(active.length, 1)] || riders[0];
    const type = i % 2 === 0 ? 'payout' : 'remittance';
    const settledAt = i <= 6 ? daysAgo(0) : daysAgo(i);
    docs.push({
      _id: oid(),
      riderId: rider._id,
      type,
      amount: money(100, 900, i),
      note: `DEMO_SEED ${type}`,
      settledAt,
      createdAt: settledAt,
      updatedAt: settledAt,
    });
  }
  await col('ridersettlements').insertMany(docs);
}

async function seedEnquiries(customers) {
  const docs = [];
  for (let i = 1; i <= COUNT; i += 1) {
    const customer = customers[(i - 1) % customers.length];
    const status = pick(['searching', 'found', 'not_found'], i);
    const createdAt = daysAgo(i);
    docs.push({
      enquiryNumber: `DEMO-ENQ-${pad(i, 3)}`,
      deviceId: `demo-device-${pad(i)}`,
      productName: `${pick(PRODUCT_NAMES, i + 2)} request`,
      description: 'Looking for a demo heritage product.',
      market: pick(MARKETS, i),
      customerName: customer.name,
      customerMobile: customer.mobile,
      status,
      responseNote:
        status === 'searching'
          ? ''
          : status === 'found'
            ? 'Item located'
            : 'Not available',
      orderPrice: status === 'found' ? money(400, 1800, i) : null,
      updates: [
        {
          title: 'Enquiry received',
          detail: 'DEMO_SEED enquiry created',
          at: createdAt,
        },
      ],
      source: 'customer_app',
      createdAt,
      updatedAt: createdAt,
    });
  }
  return Enquiry.insertMany(docs);
}

async function seedEnquiryOrders(enquiries, customers) {
  const docs = [];
  for (let i = 1; i <= COUNT; i += 1) {
    const enquiry = enquiries[(i - 1) % enquiries.length];
    const customer = customers[(i - 1) % customers.length];
    const price = enquiry.orderPrice || money(400, 1600, i);
    const qty = 1 + (i % 2);
    const createdAt = daysAgo(i);
    docs.push({
      _id: oid(),
      orderNumber: `DEMO-EO-${pad(i, 3)}`,
      deviceId: `demo-device-${pad(i)}`,
      enquiryId: enquiry._id,
      enquiryNumber: enquiry.enquiryNumber,
      productName: enquiry.productName,
      price,
      quantity: qty,
      lineTotal: price * qty,
      market: enquiry.market,
      customerName: customer.name,
      customerMobile: customer.mobile,
      deliveryNote: 'DEMO_SEED enquiry order',
      status: pick(
        ['placed', 'confirming', 'out_for_delivery', 'delivered', 'cancelled'],
        i
      ),
      source: 'customer_app',
      createdAt,
      updatedAt: createdAt,
    });
  }
  await col('enquiryorders').insertMany(docs);
}

async function seedSupport(customers) {
  const docs = [];
  for (let i = 1; i <= COUNT; i += 1) {
    const customer = customers[(i - 1) % customers.length];
    const createdAt = daysAgo(i);
    docs.push({
      _id: oid(),
      ticketNumber: `DEMO-SUP-${pad(i, 3)}`,
      deviceId: `demo-device-${pad(i)}`,
      message: pick(
        [
          'Order delayed, please help.',
          'Need invoice for my purchase.',
          'Wrong item received.',
          'How do I change delivery address?',
          'Payment deducted twice.',
        ],
        i
      ),
      customerName: customer.name,
      customerMobile: customer.mobile,
      email: customer.email,
      status: i % 3 === 0 ? 'resolved' : 'open',
      adminNote: i % 3 === 0 ? 'Resolved in demo seed' : '',
      source: 'customer_app',
      createdAt,
      updatedAt: createdAt,
    });
  }
  await col('supportmessages').insertMany(docs);
}

async function seedReturns(orders) {
  const delivered = orders.filter((o) => o.status === 'delivered');
  const base = delivered.length ? delivered : orders;
  const docs = [];
  for (let i = 1; i <= COUNT; i += 1) {
    const order = base[(i - 1) % base.length];
    const item = order.items?.[0] || {
      productId: '',
      vendorId: '',
      shopName: 'Shop',
      name: 'Demo item',
      category: '',
      price: 500,
      imageUrl: '',
    };
    const createdAt = daysAgo(i);
    const type = i % 2 === 0 ? 'refund' : 'exchange';
    docs.push({
      requestNumber: `DEMO-RET-${pad(i, 3)}`,
      cartOrderId: order._id,
      orderNumber: order.orderNumber,
      deviceId: order.deviceId,
      customerName: order.customerName,
      customerMobile: order.customerMobile,
      type,
      suggestedType: type,
      status: pick(
        [
          'requested',
          'approved',
          'return_pay_pending',
          'refunded',
          'exchanged',
          'rejected',
        ],
        i
      ),
      reason: 'damaged',
      reasonNote: 'DEMO_SEED return request',
      items: [
        {
          productId: item.productId,
          vendorId: item.vendorId,
          shopName: item.shopName,
          name: item.name,
          category: item.category,
          quantity: 1,
          unitPrice: item.price,
          lineTotal: item.price,
          imageUrl: item.imageUrl || '',
        },
      ],
      refundAmountInr: item.price || 0,
      assignedVendorId: item.vendorId || '',
      statusTimestamps: {
        requestedAt: createdAt,
        approvedAt: i % 3 === 0 ? createdAt : null,
        rejectedAt: null,
        closedAt: null,
      },
      createdAt,
      updatedAt: createdAt,
    });
  }
  return ReturnRequest.insertMany(docs);
}

async function seedPriceRequests(vendors, products, customers) {
  const docs = [];
  for (let i = 1; i <= COUNT; i += 1) {
    const product = products[(i - 1) % products.length];
    const vendor =
      vendors.find((v) => String(v._id) === String(product.vendorId)) ||
      vendors[(i - 1) % vendors.length];
    const customer = customers[(i - 1) % customers.length];
    const listed = product.price;
    const requested = Math.max(99, listed - money(20, 180, i));
    const createdAt = daysAgo(i);
    docs.push({
      requestNumber: `DEMO-PR-${pad(i, 3)}`,
      deviceId: `demo-device-${pad(i)}`,
      productId: String(product._id),
      vendorId: String(vendor._id),
      shopId: vendor.shopId,
      productName: product.name,
      imageUrl: '',
      listedPrice: listed,
      requestedPrice: requested,
      acceptedPrice: i % 4 === 0 ? requested : null,
      acceptedAt: i % 4 === 0 ? createdAt : null,
      acceptedUntil: i % 4 === 0 ? daysAgo(-1) : null,
      minPrice: product.minPrice ?? listed - 200,
      maxPrice: product.maxPrice ?? listed + 100,
      quantity: 1,
      bidAttempt: 1,
      rejectCount: i % 5 === 0 ? 1 : 0,
      bidHistory: [
        {
          attempt: 1,
          price: requested,
          status:
            i % 4 === 0 ? 'accepted' : i % 5 === 0 ? 'rejected' : 'submitted',
          at: createdAt,
          note: 'DEMO_SEED bid',
        },
      ],
      customerName: customer.name,
      customerMobile: customer.mobile,
      market: vendor.market,
      status: pick(['pending', 'accepted', 'rejected', 'expired'], i),
      vendorNote: '',
      adminNote: i % 5 === 0 ? 'DEMO_SEED note' : '',
      createdAt,
      updatedAt: createdAt,
    });
  }
  return PriceRequest.insertMany(docs);
}

async function seedPasswordResets(customers, riders) {
  const customerDocs = [];
  for (let i = 1; i <= COUNT; i += 1) {
    const customer = customers[(i - 1) % customers.length];
    const createdAt = daysAgo(i);
    customerDocs.push({
      _id: oid(),
      mobile: customer.mobile,
      accountId: customer._id,
      customerName: customer.name,
      customerEmail: customer.email,
      deviceId: `demo-device-${pad(i)}`,
      status: i <= 10 ? 'pending' : i <= 15 ? 'completed' : 'rejected',
      adminNote: i > 10 ? 'Demo reset handled' : '',
      completedAt: i > 10 ? createdAt : null,
      createdAt,
      updatedAt: createdAt,
    });
  }
  await col('passwordresetrequests').insertMany(customerDocs);

  const riderDocs = [];
  for (let i = 1; i <= COUNT; i += 1) {
    const rider = riders[(i - 1) % riders.length];
    const createdAt = daysAgo(i);
    riderDocs.push({
      _id: oid(),
      phone: rider.phone,
      riderId: rider._id,
      riderName: rider.fullName,
      status: pick(['pending', 'completed', 'rejected'], i),
      adminNote: i % 3 === 0 ? 'Demo rider reset handled' : '',
      completedAt: i % 3 === 0 ? createdAt : null,
      createdAt,
      updatedAt: createdAt,
    });
  }
  await col('riderpasswordresetrequests').insertMany(riderDocs);
}

async function seedCheckoutCharges() {
  const docs = [];
  for (let i = 1; i <= COUNT; i += 1) {
    const createdAt = daysAgo(i);
    docs.push({
      _id: oid(),
      label: `DEMO Charge ${pad(i)}`,
      scope: i % 3 === 0 ? 'category' : 'universal',
      categoryName: i % 3 === 0 ? pick(CATEGORIES, i) : '',
      amountInr: money(10, 80, i),
      applyPer: i % 4 === 0 ? 'line' : 'order',
      isActive: i % 5 !== 0,
      sortOrder: i,
      createdAt,
      updatedAt: createdAt,
    });
  }
  await col('checkoutchargerules').insertMany(docs);
}

async function seedAddressesAndWishlists(products, vendors) {
  const addressDocs = [];
  const wishlistDocs = [];
  for (let i = 1; i <= COUNT; i += 1) {
    const deviceId = `demo-device-${pad(i)}`;
    const now = daysAgo(i);
    addressDocs.push({
      _id: oid(),
      deviceId,
      addresses: [
        {
          id: `demo-addr-home-${pad(i)}`,
          label: 'Home',
          savedAs: 'Home',
          line1: `Demo House ${i}`,
          line2: pick(MARKETS, i),
          landmark: 'Near demo market',
          city: 'Lucknow',
          pincode: `2260${pad(i % 10)}`,
          isDefault: true,
        },
        {
          id: `demo-addr-work-${pad(i)}`,
          label: 'Work',
          savedAs: 'Office',
          line1: `Office ${i}`,
          line2: pick(MARKETS, i + 1),
          landmark: '',
          city: 'Lucknow',
          pincode: `2261${pad(i % 10)}`,
          isDefault: false,
        },
      ],
      createdAt: now,
      updatedAt: now,
    });

    const picks = [
      products[(i - 1) % products.length],
      products[i % products.length],
    ].filter(Boolean);
    wishlistDocs.push({
      _id: oid(),
      deviceId,
      items: picks.map((product) => {
        const vendor =
          vendors.find((v) => String(v._id) === String(product.vendorId)) ||
          vendors[0];
        return {
          productId: String(product._id),
          vendorId: String(product.vendorId),
          shopId: vendor?.shopId || '',
          shopName: vendor?.shopName || 'Shop',
          name: product.name,
          category: product.categoryName || '',
          categoryName: product.categoryName || '',
          price: product.price,
          minPrice: product.minPrice ?? null,
          maxPrice: product.maxPrice ?? null,
          imageUrl: '',
          imageUrls: [],
          market: vendor?.market || 'Aminabad',
          inStock: true,
          customerVisible: true,
          description: product.description || '',
          details: product.details || '',
        };
      }),
      createdAt: now,
      updatedAt: now,
    });
  }

  await col('customeraddresses').insertMany(addressDocs);
  await col('wishlists').insertMany(wishlistDocs);
}

async function main() {
  console.log('Connecting to MongoDB…');
  await connectDb();
  await ensureAdmin();

  console.log('Wiping existing business/demo data (admin login kept)…');
  await wipeAllBusinessData();

  if (CLEAR_ONLY) {
    console.log('\nDemo data cleared. Admin panel collections are empty.');
    await disconnectDb();
    process.exit(0);
  }

  const passwordHash = await bcrypt.hash(DEMO_PASSWORD, 12);

  console.log('Seeding vendors…');
  const vendors = await seedVendors(passwordHash);

  console.log('Seeding catalog…');
  const products = await seedCatalog(vendors);

  console.log('Seeding subscription requests…');
  await seedSubscriptions(vendors);

  console.log('Seeding riders…');
  const riders = await seedRiders(passwordHash);

  console.log('Seeding customers…');
  const customers = await seedCustomers(passwordHash);

  console.log('Seeding cart orders…');
  const orders = await seedCartOrders(vendors, products, riders, customers);

  console.log('Seeding UPI payments…');
  await seedUpiPayments(orders, customers);

  console.log('Seeding rider settlements…');
  await seedSettlements(riders);

  console.log('Seeding enquiries…');
  const enquiries = await seedEnquiries(customers);

  console.log('Seeding enquiry orders…');
  await seedEnquiryOrders(enquiries, customers);

  console.log('Seeding support tickets…');
  await seedSupport(customers);

  console.log('Seeding returns…');
  await seedReturns(orders);

  console.log('Seeding price requests…');
  await seedPriceRequests(vendors, products, customers);

  console.log('Seeding password resets…');
  await seedPasswordResets(customers, riders);

  console.log('Seeding checkout charges…');
  await seedCheckoutCharges();

  console.log('Seeding addresses & wishlists…');
  await seedAddressesAndWishlists(products, vendors);

  console.log('\nDemo data loaded into admin panel (~20 each):');
  console.log(`  Vendors: ${vendors.length}`);
  console.log(`  Products: ${products.length}`);
  console.log(`  Riders: ${riders.length}`);
  console.log(`  Customers: ${customers.length}`);
  console.log(`  Cart orders: ${orders.length}`);
  console.log(`  Demo password: ${DEMO_PASSWORD}`);
  console.log('  Later clear with: npm run seed:demo:clear');

  await disconnectDb();
  process.exit(0);
}

main().catch(async (error) => {
  console.error('Demo seed failed:', error);
  try {
    await disconnectDb();
  } catch (_) {
    // ignore
  }
  process.exit(1);
});
