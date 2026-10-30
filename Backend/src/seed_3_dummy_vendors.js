const { connectDb, disconnectDb } = require('./config/db');
const Vendor = require('./models/Vendor');
const bcrypt = require('bcryptjs');

async function seedVendors() {
  console.log('Connecting to database...');
  await connectDb();

  const passwordHash = await bcrypt.hash('123456', 12);

  const dummyVendors = [
    {
      shopId: `SHOP_LKN_001`,
      shopName: 'Royal Chikan Emporium',
      shopTagline: 'Handcrafted authentic Chikankari kurtas & sarees',
      ownerName: 'Mohd. Tariq Siddiqui',
      mobile: '9876543210',
      category: 'Chikan & Embroidery',
      market: 'Aminabad',
      location: 'Shop No 42, Main Market, Aminabad, Lucknow',
      description: 'Specializing in fine handmade Chikankari work with premium cotton & silk fabrics.',
      subscriptionPlan: 'gold',
      billingMode: 'subscription',
      subscriptionActive: true,
      subscriptionActivatedAt: new Date(),
      unitsSold: 24,
      completedOrdersCount: 18,
      status: 'active',
      passwordHash,
    },
    {
      shopId: `SHOP_LKN_002`,
      shopName: 'Nawab Jewels & Handicrafts',
      shopTagline: 'Traditional Kundan, Meenakari & Kundan Jewelry',
      ownerName: 'Sunil Kumar Rastogi',
      mobile: '9876543211',
      category: 'Artificial Jewelry & Accessories',
      market: 'Chowk',
      location: '12/A Johari Bazar, Chowk, Lucknow',
      description: 'Heritage bridal artificial jewelry, designer bangles & traditional oxidized accessories.',
      subscriptionPlan: 'standard',
      billingMode: 'subscription',
      subscriptionActive: true,
      subscriptionActivatedAt: new Date(),
      unitsSold: 15,
      completedOrdersCount: 12,
      status: 'active',
      passwordHash,
    },
    {
      shopId: `SHOP_LKN_003`,
      shopName: 'Hazratganj Toy & Gift Corner',
      shopTagline: 'Best wooden toys, plushies & birthday gifts',
      ownerName: 'Amitav Banerjee',
      mobile: '9876543212',
      category: 'Toys & Gift Shop',
      market: 'Hazratganj',
      location: 'Ganj Plaza, Level 1, Hazratganj, Lucknow',
      description: 'Wide collection of educational toys, soft plush items, and personalized gifts for all ages.',
      subscriptionPlan: 'basic',
      billingMode: 'free',
      subscriptionActive: false,
      unitsSold: 0,
      completedOrdersCount: 0,
      status: 'pending',
      passwordHash,
    },
  ];

  console.log('Seeding 3 dummy vendors...');

  for (const vData of dummyVendors) {
    // Upsert by mobile to avoid duplicate key errors if run multiple times
    const vendor = await Vendor.findOneAndUpdate(
      { mobile: vData.mobile },
      { $set: vData },
      { upsert: true, new: true }
    );
    console.log(`✔ Vendor Created/Updated: "${vendor.shopName}" (${vendor.shopId}) - Status: ${vendor.status} - Market: ${vendor.market}`);
  }

  const totalCount = await Vendor.countDocuments();
  console.log(`\n🎉 Total Vendors in Local Database: ${totalCount}`);

  await disconnectDb();
}

seedVendors().catch((err) => {
  console.error('Error seeding vendors:', err);
  process.exit(1);
});
