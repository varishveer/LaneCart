/**
 * Comprehensive Database Setup & Demo Data Seeder
 * Populates at least 10 high-quality rows in EVERY collection for demo testing.
 */
require('dotenv').config();

const bcrypt = require('bcryptjs');
const mongoose = require('mongoose');
const { connectDb, disconnectDb } = require('../config/db');

// Models
const Admin = require('../models/Admin');
const Vendor = require('../models/Vendor');
const ProductCategory = require('../models/ProductCategory');
const Product = require('../models/Product');
const MarketplaceMarket = require('../models/MarketplaceMarket');
const MarketplaceCategory = require('../models/MarketplaceCategory');
const Coupon = require('../models/Coupon');
const ProductReview = require('../models/ProductReview');
const Order = require('../models/Order');
const CartOrder = require('../models/CartOrder');
const Rider = require('../models/Rider');
const ReturnRequest = require('../models/ReturnRequest');
const Enquiry = require('../models/Enquiry');
const PriceRequest = require('../models/PriceRequest');
const SubscriptionChangeRequest = require('../models/SubscriptionChangeRequest');
const SupportMessage = require('../models/SupportMessage');
const PasswordResetRequest = require('../models/PasswordResetRequest');
const RiderPasswordResetRequest = require('../models/RiderPasswordResetRequest');
const CustomerAccount = require('../models/CustomerAccount');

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

function pick(list, i) {
  return list[i % list.length];
}

function money(min, max, i) {
  return min + ((i * 137) % (max - min + 1));
}

function oid() {
  return new mongoose.Types.ObjectId();
}

const MARKETS = [
  'Aminabad',
  'Hazratganj',
  'Chowk',
  'Alambagh',
  'Gomti Nagar',
  'Charbagh',
  'Indira Nagar',
  'Mahanagar',
  'Aliganj',
  'Janpath Market',
];

const CATEGORIES = [
  'Chikan & Embroidery',
  'Artificial Jewelry & Accessories',
  'Decorative Items',
  'Toys & Gift Shop',
  "Women's Clothing",
  "Men's Traditional Wear",
  'Fragrances & Attar',
  'Leather & Footwear',
  'Lucknowi Sweets & Snacks',
  'Home Decor & Handicrafts',
];

const FIRST_NAMES = [
  'Aarav', 'Diya', 'Kabir', 'Anaya', 'Rohan', 'Isha', 'Vivaan', 'Meera',
  'Arjun', 'Sara', 'Dev', 'Nisha', 'Yash', 'Pooja', 'Kunal', 'Riya', 'Aman'
];

const LAST_NAMES = [
  'Sharma', 'Verma', 'Singh', 'Khan', 'Gupta', 'Yadav', 'Ali', 'Patel',
  'Mishra', 'Ansari'
];

const SHOP_NAMES = [
  'Heritage Chikan House',
  'Royal Attar & Perfumers',
  'Classic Jewelry Emporium',
  'Nawab Fabrics & Sarees',
  'Aminabad Zari Art',
  'Lucknow Handicrafts Hub',
  'Pearl Fashion Studio',
  'Awadh Traditional Store',
  'Zeenat Dupatta Corner',
  'Begum Collection Mart',
  'Mughal Decor Gallery',
  'Shahi Sweet Center',
];

const PRODUCTS_DATA = [
  { name: 'Pure Cotton Lucknowi Chikan Kurta', price: 1299, min: 1099, max: 1450, cat: 'Chikan & Embroidery' },
  { name: 'Handcrafted Georgette Anarkali Suit', price: 2499, min: 2199, max: 2799, cat: 'Chikan & Embroidery' },
  { name: 'Traditional Rooh Gulab Attar (12ml)', price: 499, min: 399, max: 599, cat: 'Fragrances & Attar' },
  { name: 'Oud Al-Maliki Premium Attar', price: 950, min: 800, max: 1100, cat: 'Fragrances & Attar' },
  { name: 'Kundan Meenakari Jhumka Earrings', price: 650, min: 500, max: 750, cat: 'Artificial Jewelry & Accessories' },
  { name: 'Royal Jadau Choker Necklace Set', price: 1850, min: 1600, max: 2100, cat: 'Artificial Jewelry & Accessories' },
  { name: 'Handwoven Banarasi Silk Zari Saree', price: 3499, min: 3100, max: 3800, cat: "Women's Clothing" },
  { name: 'Embroidered Mulmul Dupatta', price: 599, min: 450, max: 699, cat: "Women's Clothing" },
  { name: 'Linen Kurta Pajama for Men', price: 1499, min: 1299, max: 1699, cat: "Men's Traditional Wear" },
  { name: 'Classic Embroidered Nehru Jacket', price: 1799, min: 1550, max: 1999, cat: "Men's Traditional Wear" },
  { name: 'Carved Brass Oil Diya Lamp', price: 450, min: 350, max: 550, cat: 'Home Decor & Handicrafts' },
  { name: 'Wooden Inlay Decorative Jewelry Box', price: 799, min: 650, max: 899, cat: 'Home Decor & Handicrafts' },
  { name: 'Pure Mojari Jutti with Zardozi Work', price: 899, min: 750, max: 999, cat: 'Leather & Footwear' },
  { name: 'Famous Lucknowi Revdi & Gajak Pack', price: 320, min: 280, max: 360, cat: 'Lucknowi Sweets & Snacks' },
];

async function seedAll() {
  console.log('--- Clearing old collections ---');
  const collections = [
    'admins', 'vendors', 'productcategories', 'products', 'marketplacemarkets',
    'marketplacecategories', 'riders', 'customeraccounts', 'cartorders', 'orders',
    'coupons', 'productreviews', 'enquiries', 'enquiryorders', 'pricerequests',
    'returnrequests', 'subscriptionchangerequests', 'supportmessages', 'ridersettlements',
    'riderpasswordresetrequests', 'passwordresetrequests', 'upipaymentrequests',
    'checkoutchargerules', 'customeraddresses', 'wishlists'
  ];

  for (const name of collections) {
    try {
      await col(name).deleteMany({});
    } catch (_) {}
  }

  const demoPassword = 'Demo@12345';
  const adminPassword = process.env.SEED_ADMIN_PASSWORD || 'Admin@12345';
  const demoHash = await bcrypt.hash(demoPassword, 12);
  const adminHash = await bcrypt.hash(adminPassword, 12);

  // 1. Admins (10 rows)
  console.log('Seeding Admins (10)...');
  const adminRoles = [
    { name: process.env.SEED_ADMIN_NAME || 'Lane Cart Admin', email: process.env.SEED_ADMIN_EMAIL || 'admin@lanecart.in', role: 'superadmin' },
    { name: 'Operations Lead Admin', email: 'operations@lanecart.in', role: 'admin' },
    { name: 'Catalog Manager Admin', email: 'catalog@lanecart.in', role: 'admin' },
    { name: 'Customer Support Lead', email: 'support.lead@lanecart.in', role: 'admin' },
    { name: 'Finance & Payouts Admin', email: 'finance@lanecart.in', role: 'admin' },
    { name: 'Rider Dispatch Manager', email: 'dispatch@lanecart.in', role: 'admin' },
    { name: 'Vendor Verification Admin', email: 'vendor.audit@lanecart.in', role: 'admin' },
    { name: 'Marketing & Promotions Admin', email: 'marketing@lanecart.in', role: 'admin' },
    { name: 'Compliance & Safety Admin', email: 'compliance@lanecart.in', role: 'admin' },
    { name: 'Regional Territory Admin', email: 'regional.lucknow@lanecart.in', role: 'admin' },
  ];
  const adminDocs = adminRoles.map(a => ({
    name: a.name,
    email: a.email,
    passwordHash: a.role === 'superadmin' ? adminHash : demoHash,
    role: a.role,
    isActive: true,
  }));
  await Admin.insertMany(adminDocs);

  // 2. Marketplace Markets (10 rows)
  console.log('Seeding Marketplace Markets (10)...');
  const marketDocs = MARKETS.map((m, idx) => ({
    name: m,
    slug: m.toLowerCase().replace(/[^a-z0-9]+/g, '-'),
    city: 'Lucknow',
    sortOrder: idx + 1,
    isActive: true,
  }));
  await MarketplaceMarket.insertMany(marketDocs);

  // 3. Marketplace Categories (10 rows)
  console.log('Seeding Marketplace Categories (10)...');
  const catDocs = CATEGORIES.map((c, idx) => ({
    name: c,
    slug: c.toLowerCase().replace(/[^a-z0-9]+/g, '-'),
    icon: idx % 2 === 0 ? 'store' : 'category',
    sortOrder: idx + 1,
    isActive: true,
  }));
  await MarketplaceCategory.insertMany(catDocs);

  // 4. Vendors (12 rows)
  console.log('Seeding Vendors (12)...');
  const vendorDocs = [];
  for (let i = 0; i < 12; i++) {
    const status = i < 8 ? 'active' : i === 8 || i === 9 ? 'pending' : i === 10 ? 'suspended' : 'rejected';
    const plan = pick(['gold', 'standard', 'basic'], i);
    const createdAt = daysAgo(20 - i);
    vendorDocs.push({
      shopId: `SHOP${pad(i + 1, 3)}`,
      shopName: SHOP_NAMES[i],
      ownerName: `${pick(FIRST_NAMES, i)} ${pick(LAST_NAMES, i)}`,
      mobile: `98100${pad(i + 1, 5)}`,
      category: pick(CATEGORIES, i),
      market: pick(MARKETS, i),
      location: `Shop No. ${12 + i * 3}, Main Lane, ${pick(MARKETS, i)}`,
      description: `Authentic traditional shop specializing in ${pick(CATEGORIES, i)}.`,
      subscriptionPlan: plan,
      billingMode: status === 'active' && i % 2 === 0 ? 'subscription' : 'free',
      subscriptionActive: status === 'active' && i % 2 === 0,
      subscriptionActivatedAt: status === 'active' ? daysAgo(15) : null,
      subscriptionExpiresAt: status === 'active' ? daysAgo(-30) : null,
      unitsSold: money(20, 150, i),
      completedOrdersCount: money(15, 80, i),
      passwordHash: demoHash,
      status,
      rejectionReason: status === 'rejected' ? 'Shop license verification pending' : null,
      approvedAt: status === 'active' ? createdAt : null,
      createdAt,
      updatedAt: createdAt,
    });
  }
  const vendors = await Vendor.insertMany(vendorDocs);

  // 5. Product Categories (linked to vendors - 12 rows)
  console.log('Seeding Product Categories (12)...');
  const prodCatDocs = [];
  vendors.forEach((v, idx) => {
    prodCatDocs.push({
      vendorId: v._id,
      name: v.category || pick(CATEGORIES, idx),
      isActive: true,
      sortOrder: 1,
    });
  });
  const prodCategories = await ProductCategory.insertMany(prodCatDocs);

  // 6. Products (14 rows)
  console.log('Seeding Products (14)...');
  const productDocs = PRODUCTS_DATA.map((p, idx) => {
    const vendor = vendors[idx % vendors.length];
    const cat = prodCategories[idx % prodCategories.length];
    return {
      vendorId: vendor._id,
      categoryId: cat._id,
      categoryName: cat.name,
      name: p.name,
      price: p.price,
      minPrice: p.min,
      maxPrice: p.max,
      description: `Premium quality ${p.name}. Sourced directly from artisans in Lucknow.`,
      details: 'Handcrafted authentic material with quality finish.',
      stockLeft: 10 + (idx * 5) % 40,
      unitsSold: 5 + (idx * 3) % 50,
      inStock: true,
      isActive: true,
    };
  });
  const products = await Product.insertMany(productDocs);

  // 7. Riders (10 rows)
  console.log('Seeding Riders (10)...');
  const riderDocs = [];
  for (let i = 0; i < 10; i++) {
    const status = i < 7 ? 'active' : i < 9 ? 'pending' : 'suspended';
    const createdAt = daysAgo(18 - i);
    riderDocs.push({
      fullName: `${pick(FIRST_NAMES, i + 3)} ${pick(LAST_NAMES, i + 2)}`,
      phone: `90100${pad(i + 1, 5)}`,
      email: `rider${pad(i + 1)}@lanecart.in`,
      city: 'Lucknow',
      aadhaar: `4321${pad(i + 1, 8)}`,
      pan: `LCART${pad(i + 1, 4)}K`,
      vehicleType: pick(['Bike', 'Scooter', 'EV'], i),
      vehicleNumber: `UP32 DEMO ${pad(i + 1)}`,
      vehicleModel: pick(['Hero Splendor', 'Honda Activa', 'TVS Jupiter', 'Bajaj Pulsar'], i),
      vehicleColor: pick(['Black', 'Blue', 'Grey', 'Red'], i),
      licence: `UP32-2023-${pad(i + 1, 6)}`,
      rcStatus: 'Active',
      insurance: 'Active',
      accountHolder: `${pick(FIRST_NAMES, i + 3)} ${pick(LAST_NAMES, i + 2)}`,
      bankName: pick(['State Bank of India', 'HDFC Bank', 'ICICI Bank', 'Punjab National Bank'], i),
      accountNumber: `20394857${pad(i + 1, 4)}`,
      ifsc: 'SBIN0001234',
      upiId: `rider${pad(i + 1)}@oksbi`,
      payoutMode: 'Daily settlement',
      passwordHash: demoHash,
      status,
      approvedAt: status === 'active' ? createdAt : null,
      isOnline: status === 'active' && i % 2 === 0,
      lastOnlineAt: status === 'active' ? daysAgo(0) : null,
      createdAt,
      updatedAt: createdAt,
    });
  }
  const riders = await Rider.insertMany(riderDocs);

  // 8. Customer Accounts (10 rows)
  console.log('Seeding Customer Accounts (10)...');
  const customerDocs = [];
  for (let i = 0; i < 10; i++) {
    customerDocs.push({
      mobile: `92100${pad(i + 1, 5)}`,
      email: `customer${pad(i + 1)}@gmail.com`,
      name: `${pick(FIRST_NAMES, i + 5)} ${pick(LAST_NAMES, i + 3)}`,
      passwordHash: demoHash,
      passwordRevision: 1,
      createdAt: daysAgo(25 - i),
      updatedAt: daysAgo(25 - i),
    });
  }
  const customers = await CustomerAccount.insertMany(customerDocs);

  // 9. Cart Orders (10 rows)
  console.log('Seeding Cart Orders (10)...');
  const cartOrderDocs = [];
  const activeRiders = riders.filter(r => r.status === 'active');
  const cartStatuses = ['delivered', 'out_for_delivery', 'confirming', 'delivered', 'placed', 'delivered', 'cancelled', 'out_for_delivery', 'delivered', 'confirming'];

  for (let i = 0; i < 10; i++) {
    const vendor = vendors[i % vendors.length];
    const product = products[i % products.length];
    const customer = customers[i % customers.length];
    const status = cartStatuses[i];
    const qty = 1 + (i % 2);
    const lineTotal = product.price * qty;
    const platformFee = 20;
    const totalAmount = lineTotal + platformFee;
    const createdAt = daysAgo(10 - i);
    const assignedRider = (status === 'out_for_delivery' || status === 'delivered') ? activeRiders[i % activeRiders.length] : null;

    cartOrderDocs.push({
      orderNumber: `LC-ORD-${pad(i + 1, 4)}`,
      deviceId: `device-cust-${pad(i + 1)}`,
      customerName: customer.name,
      customerMobile: customer.mobile,
      market: vendor.market,
      items: [{
        productId: String(product._id),
        vendorId: String(vendor._id),
        shopId: vendor.shopId,
        shopName: vendor.shopName,
        name: product.name,
        category: product.categoryName,
        price: product.price,
        quantity: qty,
        imageUrl: '',
        lineTotal,
      }],
      subtotal: lineTotal,
      platformFee,
      otherCharges: 0,
      totalAmount,
      itemCount: qty,
      status,
      paymentMethod: i % 2 === 0 ? 'upi' : 'cod',
      paymentStatus: status === 'delivered' ? 'paid' : (i % 2 === 0 ? 'paid' : 'cod'),
      paymentDetail: i % 2 === 0 ? 'UPI transaction verified' : 'Cash on delivery',
      paymentTransactionId: i % 2 === 0 ? `UPI-TXN-${pad(i + 1, 6)}` : '',
      deliveryAddress: `Plot ${15 + i}, Sector ${1 + (i % 5)}, ${vendor.market}, Lucknow`,
      note: 'Please deliver between 2 PM to 6 PM.',
      statusTimestamps: {
        placedAt: createdAt,
        packingAt: new Date(createdAt.getTime() + 30 * 60 * 1000),
        outForDeliveryAt: assignedRider ? new Date(createdAt.getTime() + 90 * 60 * 1000) : null,
        deliveredAt: status === 'delivered' ? new Date(createdAt.getTime() + 180 * 60 * 1000) : null,
      },
      assignedRiderId: assignedRider ? assignedRider._id : null,
      assignedRiderName: assignedRider ? assignedRider.fullName : '',
      riderEarning: assignedRider ? 45 : 0,
      vendorPhone: vendor.mobile,
      vendorAddress: `${vendor.location}, Lucknow`,
      createdAt,
      updatedAt: createdAt,
    });
  }
  const cartOrders = await CartOrder.insertMany(cartOrderDocs);

  // 10. Direct Vendor Orders (10 rows)
  console.log('Seeding Direct Vendor Orders (10)...');
  const directOrderDocs = [];
  for (let i = 0; i < 10; i++) {
    const vendor = vendors[i % vendors.length];
    const product = products[i % products.length];
    const customer = customers[i % customers.length];
    const qty = 1 + (i % 3);
    const unitPrice = product.price;
    const lineTotal = unitPrice * qty;
    directOrderDocs.push({
      vendorId: vendor._id,
      orderNumber: `DIR-ORD-${pad(i + 1, 4)}`,
      customerName: customer.name,
      items: [{
        productId: product._id,
        name: product.name,
        quantity: qty,
        unitPrice,
        lineTotal,
      }],
      note: 'Packed gift wrap requested',
      paymentMethod: i % 2 === 0 ? 'Online Payment' : 'Store Pickup Cash',
      deliveryFee: 40,
      totalAmount: lineTotal + 40,
      status: pick(['new', 'preparing', 'ready', 'delivered'], i),
      source: 'admin',
      createdAt: daysAgo(8 - i),
      updatedAt: daysAgo(8 - i),
    });
  }
  await Order.insertMany(directOrderDocs);

  // 11. Coupons (10 rows)
  console.log('Seeding Coupons (10)...');
  const couponData = [
    { code: 'WELCOME50', desc: 'Flat ₹50 off on first order', type: 'fixed', val: 50, min: 299 },
    { code: 'LUCKNOW100', desc: '₹100 off on heritage market items', type: 'fixed', val: 100, min: 799 },
    { code: 'FESTIVE20', desc: '20% off for festival shopping', type: 'percent', val: 20, min: 999 },
    { code: 'FREESHIP', desc: 'Free delivery on orders above ₹499', type: 'fixed', val: 40, min: 499 },
    { code: 'CHIKAN15', desc: '15% off on all Chikan kurtas and sarees', type: 'percent', val: 15, min: 899 },
    { code: 'NAWAB10', desc: '10% instant discount across entire order', type: 'percent', val: 10, min: 500 },
    { code: 'DIWALI50', desc: '₹50 discount on traditional handicrafts', type: 'fixed', val: 50, min: 350 },
    { code: 'SUMMER10', desc: '10% off on light cotton wear', type: 'percent', val: 10, min: 400 },
    { code: 'LANECART25', desc: '₹25 flat discount on any quick order', type: 'fixed', val: 25, min: 199 },
    { code: 'VIPMEMBER', desc: '₹200 exclusive discount for VIP club', type: 'fixed', val: 200, min: 1499 },
  ];
  const couponDocs = couponData.map(c => ({
    code: c.code,
    description: c.desc,
    apps: ['customer'],
    maxRedemptions: 500,
    usedCount: money(5, 80, c.code.length),
    discountType: c.type,
    discountValue: c.val,
    minOrderAmount: c.min,
    startsAt: daysAgo(30),
    expiresAt: daysAgo(-60),
    isActive: true,
  }));
  await Coupon.insertMany(couponDocs);

  // 12. Product Reviews (10 rows)
  console.log('Seeding Product Reviews (10)...');
  const reviewDocs = [];
  const reviewComments = [
    'Superb stitching and authentic Lucknowi handwork! Loved it.',
    'Very authentic fragrance that lasts all day. Highly recommended.',
    'Amazing shine and finish on the jewelry piece. Perfect for weddings.',
    'Pure fabric and very comfortable fit. Will order again soon.',
    'Delivered on time and the packaging was excellent.',
    'Handicraft piece is breathtaking, gives a royal touch to my room.',
    'High quality material at a very fair price compared to retail shops.',
    'Got compliments from everyone at the family gathering. Beautiful!',
    'Soft fabric and lovely color match as shown in pictures.',
    'Top notch customer service and fast delivery across Lucknow.',
  ];
  for (let i = 0; i < 10; i++) {
    const prod = products[i % products.length];
    const vendor = vendors[i % vendors.length];
    const order = cartOrders[i % cartOrders.length];
    reviewDocs.push({
      productId: prod._id,
      productName: prod.name,
      vendorId: String(vendor._id),
      vendorName: vendor.shopName,
      vendorMarket: vendor.market,
      orderId: String(order._id),
      deviceId: `device-cust-${pad(i + 1)}`,
      customerName: order.customerName,
      rating: pick([5, 4, 5, 5, 4], i),
      comment: reviewComments[i],
      verifiedPurchase: true,
      status: 'approved',
      createdAt: daysAgo(7 - (i % 5)),
      updatedAt: daysAgo(7 - (i % 5)),
    });
  }
  await ProductReview.insertMany(reviewDocs);

  // 13. Enquiries (10 rows)
  console.log('Seeding Enquiries (10)...');
  const enquiryDocs = [];
  for (let i = 0; i < 10; i++) {
    const customer = customers[i % customers.length];
    const status = pick(['found', 'searching', 'found', 'not_found'], i);
    const createdAt = daysAgo(8 - i);
    enquiryDocs.push({
      enquiryNumber: `ENQ-${pad(i + 1, 3)}`,
      deviceId: `device-cust-${pad(i + 1)}`,
      productName: `Custom ${pick(CATEGORIES, i)} Request`,
      description: 'Looking for a specific handcrafted item not listed in store catalog.',
      market: pick(MARKETS, i),
      customerName: customer.name,
      customerMobile: customer.mobile,
      status,
      responseNote: status === 'found' ? 'Found at Hazratganj artisan workshop' : '',
      orderPrice: status === 'found' ? money(500, 2500, i) : null,
      updates: [{ title: 'Enquiry Received', detail: 'Our market search team is checking availability', at: createdAt }],
      source: 'customer_app',
      createdAt,
      updatedAt: createdAt,
    });
  }
  const enquiries = await Enquiry.insertMany(enquiryDocs);

  // 14. Enquiry Orders (10 rows)
  console.log('Seeding Enquiry Orders (10)...');
  const enqOrderDocs = [];
  for (let i = 0; i < 10; i++) {
    const enq = enquiries[i % enquiries.length];
    const customer = customers[i % customers.length];
    const price = enq.orderPrice || money(500, 2000, i);
    enqOrderDocs.push({
      _id: oid(),
      orderNumber: `EO-${pad(i + 1, 3)}`,
      deviceId: `device-cust-${pad(i + 1)}`,
      enquiryId: enq._id,
      enquiryNumber: enq.enquiryNumber,
      productName: enq.productName,
      price,
      quantity: 1,
      lineTotal: price,
      market: enq.market,
      customerName: customer.name,
      customerMobile: customer.mobile,
      deliveryNote: 'Direct delivery after sourcing from market',
      status: pick(['placed', 'confirming', 'out_for_delivery', 'delivered'], i),
      source: 'customer_app',
      createdAt: daysAgo(5 - (i % 4)),
      updatedAt: daysAgo(5 - (i % 4)),
    });
  }
  await col('enquiryorders').insertMany(enqOrderDocs);

  // 15. Price Requests (10 rows)
  console.log('Seeding Price Requests (10)...');
  const priceReqDocs = [];
  for (let i = 0; i < 10; i++) {
    const prod = products[i % products.length];
    const vendor = vendors[i % vendors.length];
    const customer = customers[i % customers.length];
    const listed = prod.price;
    const requested = Math.max(99, listed - 150);
    priceReqDocs.push({
      requestNumber: `PR-${pad(i + 1, 3)}`,
      deviceId: `device-cust-${pad(i + 1)}`,
      productId: String(prod._id),
      vendorId: String(vendor._id),
      shopId: vendor.shopId,
      productName: prod.name,
      imageUrl: '',
      listedPrice: listed,
      requestedPrice: requested,
      acceptedPrice: i % 2 === 0 ? requested : null,
      acceptedAt: i % 2 === 0 ? daysAgo(1) : null,
      minPrice: prod.minPrice || listed - 200,
      maxPrice: prod.maxPrice || listed + 100,
      quantity: 1,
      bidAttempt: 1,
      customerName: customer.name,
      customerMobile: customer.mobile,
      market: vendor.market,
      status: pick(['pending', 'accepted', 'rejected'], i),
      bidHistory: [{ attempt: 1, price: requested, status: 'submitted', at: daysAgo(2) }],
      createdAt: daysAgo(2),
      updatedAt: daysAgo(2),
    });
  }
  await PriceRequest.insertMany(priceReqDocs);

  // 16. Return Requests (10 rows)
  console.log('Seeding Return Requests (10)...');
  const returnDocs = [];
  for (let i = 0; i < 10; i++) {
    const order = cartOrders[i % cartOrders.length];
    const item = order.items[0];
    const type = i % 2 === 0 ? 'refund' : 'exchange';
    returnDocs.push({
      requestNumber: `RET-${pad(i + 1, 3)}`,
      cartOrderId: order._id,
      orderNumber: order.orderNumber,
      deviceId: order.deviceId,
      customerName: order.customerName,
      customerMobile: order.customerMobile,
      type,
      suggestedType: type,
      status: pick(['requested', 'approved', 'refunded', 'exchanged'], i),
      reason: 'damaged',
      reasonNote: 'Damaged item received in delivery package',
      items: [{
        productId: item.productId,
        vendorId: item.vendorId,
        shopName: item.shopName,
        name: item.name,
        category: item.category,
        quantity: 1,
        unitPrice: item.price,
        lineTotal: item.price,
        imageUrl: '',
      }],
      refundAmountInr: item.price,
      assignedVendorId: item.vendorId,
      statusTimestamps: { requestedAt: daysAgo(3), approvedAt: daysAgo(1) },
      createdAt: daysAgo(3),
      updatedAt: daysAgo(1),
    });
  }
  await ReturnRequest.insertMany(returnDocs);

  // 17. Subscription Change Requests (10 rows)
  console.log('Seeding Subscription Change Requests (10)...');
  const subReqDocs = [];
  for (let i = 0; i < 10; i++) {
    const vendor = vendors[i % vendors.length];
    const plan = pick(['gold', 'standard'], i);
    const amount = plan === 'gold' ? 999 : 499;
    const status = i < 5 ? 'approved' : i < 8 ? 'pending' : 'rejected';
    subReqDocs.push({
      vendorId: vendor._id,
      currentPlan: 'basic',
      requestedPlan: plan,
      amount,
      currency: 'INR',
      upiId: 'lanecart@upi',
      payeeName: 'Lane Cart Subscriptions',
      paymentUtr: `UTR${pad(i + 1, 4)}${money(10000, 99999, i)}`,
      utrSubmittedAt: daysAgo(5 - (i % 3)),
      paymentNote: `Vendor ${vendor.shopName} upgraded to ${plan}`,
      qrPayload: `upi://pay?pa=lanecart@upi&am=${amount}`,
      status,
      reviewedAt: status === 'approved' ? daysAgo(1) : null,
      createdAt: daysAgo(5 - (i % 3)),
      updatedAt: daysAgo(1),
    });
  }
  await SubscriptionChangeRequest.insertMany(subReqDocs);

  // 18. Support Messages (10 rows)
  console.log('Seeding Support Messages (10)...');
  const supportDocs = [];
  const ticketIssues = [
    'How do I track real-time delivery location?',
    'Need tax invoice for my Chikan purchase.',
    'Want to know if international shipping is available.',
    'Can I change my delivery address before pickup?',
    'Coupon discount was not applied during checkout.',
    'Inquiry about wholesale bulk purchase discounts.',
    'Rider was very polite and punctual. Thank you!',
    'How to register a new vendor shop on Lane Cart?',
    'Payment debited via UPI, please confirm receipt.',
    'Refund request status update inquiry.',
  ];
  for (let i = 0; i < 10; i++) {
    const customer = customers[i % customers.length];
    supportDocs.push({
      _id: oid(),
      ticketNumber: `SUP-${pad(i + 1, 3)}`,
      deviceId: `device-cust-${pad(i + 1)}`,
      message: ticketIssues[i],
      customerName: customer.name,
      customerMobile: customer.mobile,
      email: customer.email,
      status: i % 2 === 0 ? 'resolved' : 'open',
      adminNote: i % 2 === 0 ? 'Issue addressed and resolved by support staff.' : '',
      source: 'customer_app',
      createdAt: daysAgo(4 - (i % 3)),
      updatedAt: daysAgo(1),
    });
  }
  await SupportMessage.insertMany(supportDocs);

  // 19. Rider Settlements (10 rows)
  console.log('Seeding Rider Settlements (10)...');
  const settlementDocs = [];
  for (let i = 0; i < 10; i++) {
    const rider = riders[i % riders.length];
    settlementDocs.push({
      _id: oid(),
      riderId: rider._id,
      type: i % 2 === 0 ? 'payout' : 'remittance',
      amount: money(350, 1200, i),
      note: i % 2 === 0 ? 'Weekly delivery fee disbursement' : 'Daily COD cash remittance received',
      settledAt: daysAgo(i % 5),
      createdAt: daysAgo(i % 5),
      updatedAt: daysAgo(i % 5),
    });
  }
  await col('ridersettlements').insertMany(settlementDocs);

  // 20. Rider Password Reset Requests (10 rows)
  console.log('Seeding Rider Password Reset Requests (10)...');
  const riderResetDocs = [];
  for (let i = 0; i < 10; i++) {
    const rider = riders[i % riders.length];
    riderResetDocs.push({
      _id: oid(),
      phone: rider.phone,
      riderId: rider._id,
      riderName: rider.fullName,
      status: pick(['completed', 'pending', 'rejected'], i),
      adminNote: 'Verified identity via OTP phone verification',
      completedAt: i % 2 === 0 ? daysAgo(1) : null,
      createdAt: daysAgo(3),
      updatedAt: daysAgo(1),
    });
  }
  await col('riderpasswordresetrequests').insertMany(riderResetDocs);

  // 21. Customer Password Reset Requests (10 rows)
  console.log('Seeding Customer Password Reset Requests (10)...');
  const custResetDocs = [];
  for (let i = 0; i < 10; i++) {
    const customer = customers[i % customers.length];
    custResetDocs.push({
      _id: oid(),
      mobile: customer.mobile,
      accountId: customer._id,
      customerName: customer.name,
      customerEmail: customer.email,
      deviceId: `device-cust-${pad(i + 1)}`,
      status: pick(['completed', 'pending'], i),
      adminNote: 'Automated SMS OTP reset link dispatched',
      completedAt: i % 2 === 0 ? daysAgo(1) : null,
      createdAt: daysAgo(2),
      updatedAt: daysAgo(1),
    });
  }
  await col('passwordresetrequests').insertMany(custResetDocs);

  // 22. UPI Payment Requests (10 rows)
  console.log('Seeding UPI Payment Requests (10)...');
  const upiDocs = [];
  for (let i = 0; i < 10; i++) {
    const order = cartOrders[i % cartOrders.length];
    const customer = customers[i % customers.length];
    upiDocs.push({
      _id: oid(),
      transactionId: `TXN-UPI-${pad(i + 1, 6)}`,
      deviceId: `device-cust-${pad(i + 1)}`,
      customerMobile: customer.mobile,
      customerVpa: `${customer.name.toLowerCase().replace(/\s+/g, '')}@oksbi`,
      merchantVpa: 'lanecart@oksbi',
      merchantName: 'Lane Cart Lucknow',
      amountInr: order.totalAmount,
      upiAppId: pick(['gpay', 'phonepe', 'paytm'], i),
      upiAppName: pick(['Google Pay', 'PhonePe', 'Paytm'], i),
      note: `Payment for order ${order.orderNumber}`,
      status: 'paid',
      cartOrderId: order._id,
      createdAt: daysAgo(4 - (i % 3)),
      updatedAt: daysAgo(4 - (i % 3)),
    });
  }
  await col('upipaymentrequests').insertMany(upiDocs);

  // 23. Checkout Charge Rules (10 rows)
  console.log('Seeding Checkout Charge Rules (10)...');
  const chargeRuleDocs = [];
  const ruleLabels = [
    'Standard Platform Convenience Fee',
    'Eco-friendly Packaging Fee',
    'Express Delivery Surcharge',
    'Fragile Item Handling Fee',
    'Rain Protection Cover Charge',
    'Night Delivery Extra Allowance',
    'Holiday Rush Convenience Fee',
    'Heavy Package Transport Charge',
    'Gift Wrapping & Card Surcharge',
    'Peak Festive Hour Surge',
  ];
  for (let i = 0; i < 10; i++) {
    chargeRuleDocs.push({
      _id: oid(),
      label: ruleLabels[i],
      scope: i % 3 === 0 ? 'category' : 'universal',
      categoryName: i % 3 === 0 ? pick(CATEGORIES, i) : '',
      amountInr: 10 + (i * 5),
      applyPer: i % 4 === 0 ? 'line' : 'order',
      isActive: true,
      sortOrder: i + 1,
      createdAt: daysAgo(30),
      updatedAt: daysAgo(30),
    });
  }
  await col('checkoutchargerules').insertMany(chargeRuleDocs);

  // 24. Customer Saved Addresses (10 rows)
  console.log('Seeding Customer Addresses (10)...');
  const addrDocs = [];
  for (let i = 0; i < 10; i++) {
    addrDocs.push({
      _id: oid(),
      deviceId: `device-cust-${pad(i + 1)}`,
      addresses: [
        {
          id: `addr-home-${pad(i + 1)}`,
          label: 'Home',
          savedAs: 'Home',
          line1: `Flat ${101 + i * 2}, Awadh Residency`,
          line2: pick(MARKETS, i),
          landmark: 'Opposite State Bank Branch',
          city: 'Lucknow',
          pincode: `2260${pad(i + 1)}`,
          isDefault: true,
        },
        {
          id: `addr-work-${pad(i + 1)}`,
          label: 'Office',
          savedAs: 'Work',
          line1: `Cabin ${5 + i}, Cyber Tower`,
          line2: 'Vibhuti Khand, Gomti Nagar',
          landmark: 'Near High Court',
          city: 'Lucknow',
          pincode: '226010',
          isDefault: false,
        }
      ],
      createdAt: daysAgo(20),
      updatedAt: daysAgo(20),
    });
  }
  await col('customeraddresses').insertMany(addrDocs);

  // 25. Wishlists (10 rows)
  console.log('Seeding Wishlists (10)...');
  const wishDocs = [];
  for (let i = 0; i < 10; i++) {
    const prod = products[i % products.length];
    const vendor = vendors[i % vendors.length];
    wishDocs.push({
      _id: oid(),
      deviceId: `device-cust-${pad(i + 1)}`,
      items: [{
        productId: String(prod._id),
        vendorId: String(vendor._id),
        shopId: vendor.shopId,
        shopName: vendor.shopName,
        name: prod.name,
        category: prod.categoryName,
        categoryName: prod.categoryName,
        price: prod.price,
        minPrice: prod.minPrice,
        maxPrice: prod.maxPrice,
        imageUrl: '',
        imageUrls: [],
        market: vendor.market,
        inStock: true,
        customerVisible: true,
        description: prod.description,
        details: prod.details,
      }],
      createdAt: daysAgo(10),
      updatedAt: daysAgo(10),
    });
  }
  await col('wishlists').insertMany(wishDocs);

  console.log('\n=============================================');
  console.log(' DATABASE SEEDING VERIFICATION SUMMARY:');
  console.log('=============================================');

  const allCols = await mongoose.connection.db.listCollections().toArray();
  const summary = [];

  for (const c of allCols) {
    const count = await col(c.name).countDocuments();
    summary.push({ Collection: c.name, 'Rows Seeded': count });
  }

  summary.sort((a, b) => a.Collection.localeCompare(b.Collection));
  console.table(summary);

  console.log('\n✓ All collections populated with >= 10 rows for demo!');
}

async function run() {
  try {
    await connectDb();
    await seedAll();
  } catch (err) {
    console.error('Seeding error:', err);
    process.exit(1);
  } finally {
    await disconnectDb();
    process.exit(0);
  }
}

run();
