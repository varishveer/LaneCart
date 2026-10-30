const { connectDb, disconnectDb } = require('./config/db');
const MarketplaceCategory = require('./models/MarketplaceCategory');
const MarketplaceMarket = require('./models/MarketplaceMarket');
const { listPublicCategories } = require('./controllers/category.controller');
const { listPublicMarkets } = require('./controllers/market.controller');

function mockRes() {
  const res = {
    statusCode: 200,
    data: null,
    status(code) {
      this.statusCode = code;
      return this;
    },
    json(payload) {
      this.data = payload;
      return this;
    },
  };
  return res;
}

// Simulating Customer App's AppBrand default markets
const APP_BRAND_PRESET_MARKETS = [
  'Aminabad, Lucknow',
  'Chowk, Lucknow',
  'Hazratganj, Lucknow',
];

// Simulating Customer App's AppCategories default names
const APP_CATEGORIES_PRESET_NAMES = [
  'Chikan and Embroidery',
  "Women's Fashion",
  'Toys and Gifts',
  'Decorative Items',
  'Artificial Jewelry',
];

async function runCustomerSyncTest() {
  console.log('=== STARTING CUSTOMER APP SYNC VERIFICATION ===');
  await connectDb();

  // Create temporary test Category & Market in DB as if added from Admin Panel
  const testCatName = `Footwear & Shoes ${Date.now()}`;
  const testMktName = `Bhootnath Market ${Date.now()}`;

  await MarketplaceCategory.create({
    name: testCatName,
    slug: 'footwear-shoes-test',
    sortOrder: 99,
    isActive: true,
  });

  await MarketplaceMarket.create({
    name: testMktName,
    slug: 'bhootnath-market-test',
    city: 'Lucknow',
    sortOrder: 99,
    isActive: true,
  });

  console.log(`\n✔ Step 1: Created Admin Category "${testCatName}" and Market "${testMktName}"`);

  // 2. Query Public API endpoints (/api/categories and /api/markets)
  const resCat = mockRes();
  await listPublicCategories({}, resCat, (err) => { if (err) throw err; });
  const apiCategoryNames = resCat.data?.data?.categoryNames || [];

  const resMkt = mockRes();
  await listPublicMarkets({}, resMkt, (err) => { if (err) throw err; });
  const apiMarketNames = resMkt.data?.data?.marketNames || [];

  console.log('\n✔ Step 2: Querying Public APIs (/api/categories and /api/markets)');
  console.log(`  API returned ${apiCategoryNames.length} categories:`, apiCategoryNames);
  console.log(`  API returned ${apiMarketNames.length} markets:`, apiMarketNames);

  // 3. Simulate Customer App's exact Category Merging Logic (AppCategories.setDynamicCategories & MarketplaceService)
  const customerCombinedCategories = Array.from(
    new Set([...apiCategoryNames, ...APP_CATEGORIES_PRESET_NAMES])
  ).filter(Boolean);

  console.log('\n✔ Step 3: Verifying Customer App Merged Categories');
  console.log(`  Total Combined Categories in Customer App: ${customerCombinedCategories.length}`);
  console.log(`  Newly Added Category Present: ${customerCombinedCategories.includes(testCatName)}`);
  for (const preset of APP_CATEGORIES_PRESET_NAMES) {
    console.log(`  Preset Category "${preset}" Retained: ${customerCombinedCategories.includes(preset)}`);
    if (!customerCombinedCategories.includes(preset)) {
      throw new Error(`Preset category "${preset}" was lost!`);
    }
  }
  if (!customerCombinedCategories.includes(testCatName)) {
    throw new Error(`Newly added category "${testCatName}" was missing!`);
  }

  // 4. Simulate Customer App's exact Market Merging Logic (BrowseStore.setMarkets & MarketplaceService)
  const customerCombinedMarkets = Array.from(
    new Set([...apiMarketNames, ...APP_BRAND_PRESET_MARKETS])
  ).filter(Boolean);

  console.log('\n✔ Step 4: Verifying Customer App Merged Markets');
  console.log(`  Total Combined Markets in Customer App: ${customerCombinedMarkets.length}`);
  console.log(`  Newly Added Market Present: ${customerCombinedMarkets.includes(testMktName)}`);
  for (const preset of APP_BRAND_PRESET_MARKETS) {
    console.log(`  Preset Market "${preset}" Retained: ${customerCombinedMarkets.includes(preset)}`);
    if (!customerCombinedMarkets.includes(preset)) {
      throw new Error(`Preset market "${preset}" was lost!`);
    }
  }
  if (!customerCombinedMarkets.includes(testMktName)) {
    throw new Error(`Newly added market "${testMktName}" was missing!`);
  }

  // Cleanup test documents
  console.log('\n✔ Step 5: Cleaning up test documents');
  await MarketplaceCategory.deleteOne({ name: testCatName });
  await MarketplaceMarket.deleteOne({ name: testMktName });
  console.log('  Cleanup complete.');

  console.log('\n🎉 CUSTOMER APP SYNC VERIFICATION PASSED PERFECTLY!');
  await disconnectDb();
}

runCustomerSyncTest().catch((err) => {
  console.error('\n❌ CUSTOMER APP SYNC TEST FAILED:', err);
  process.exit(1);
});
