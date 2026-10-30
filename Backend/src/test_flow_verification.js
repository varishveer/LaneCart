const { connectDb, disconnectDb } = require('./config/db');
const MarketplaceCategory = require('./models/MarketplaceCategory');
const MarketplaceMarket = require('./models/MarketplaceMarket');
const Vendor = require('./models/Vendor');
const { seedDefaultCategories } = require('./utils/seedDefaultCategories');
const { seedDefaultMarkets } = require('./utils/seedDefaultMarkets');
const { listPublicCategories, listAdminCategories, createCategory, updateCategory, deleteCategory } = require('./controllers/category.controller');
const { listPublicMarkets, listAdminMarkets, createMarket, updateMarket, deleteMarket } = require('./controllers/market.controller');
const { approveVendor } = require('./controllers/admin.controller');
const { updateVendorProfileForAdmin } = require('./controllers/profile.controller');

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

async function runTest() {
  console.log('=== STARTING END-TO-END FLOW VERIFICATION ===');
  await connectDb();

  // 1. Seed Default Categories & Markets
  await seedDefaultCategories();
  await seedDefaultMarkets();

  console.log('\n✔ Step 1: Default Seeding Check');
  const catCount = await MarketplaceCategory.countDocuments();
  const mktCount = await MarketplaceMarket.countDocuments();
  console.log(`  Categories in DB: ${catCount}`);
  console.log(`  Markets in DB: ${mktCount}`);
  if (catCount === 0 || mktCount === 0) {
    throw new Error('Default seeding failed — count is 0');
  }

  // 2. Test Admin Category Creation
  console.log('\n✔ Step 2: Testing Admin Category Creation');
  const testCatName = `TestCat_${Date.now()}`;
  const reqCat = { body: { name: testCatName, icon: 'category', sortOrder: 99 } };
  const resCat = mockRes();
  await createCategory(reqCat, resCat, (err) => { if (err) throw err; });
  console.log(`  Created Category: "${testCatName}" → Status: ${resCat.statusCode}`);
  if (!resCat.data?.success) throw new Error('Category creation failed');

  // Verify created category appears in admin list & public list
  const resAdminCats = mockRes();
  await listAdminCategories({}, resAdminCats, (err) => { if (err) throw err; });
  const adminCatNames = (resAdminCats.data?.data?.categories || []).map((c) => c.name);
  console.log(`  Category in Admin List: ${adminCatNames.includes(testCatName)}`);
  if (!adminCatNames.includes(testCatName)) throw new Error('New category missing from admin list');

  const resPubCats = mockRes();
  await listPublicCategories({}, resPubCats, (err) => { if (err) throw err; });
  const pubCatNames = resPubCats.data?.data?.categoryNames || [];
  console.log(`  Category in Public List: ${pubCatNames.includes(testCatName)}`);
  if (!pubCatNames.includes(testCatName)) throw new Error('New category missing from public list');

  // 3. Test Admin Market Creation
  console.log('\n✔ Step 3: Testing Admin Market Creation');
  const testMktName = `TestMarket_${Date.now()}`;
  const reqMkt = { body: { name: testMktName, city: 'Lucknow', sortOrder: 99 } };
  const resMkt = mockRes();
  await createMarket(reqMkt, resMkt, (err) => { if (err) throw err; });
  console.log(`  Created Market: "${testMktName}" → Status: ${resMkt.statusCode}`);
  if (!resMkt.data?.success) throw new Error('Market creation failed');

  // Verify created market appears in admin list & public list
  const resAdminMkts = mockRes();
  await listAdminMarkets({}, resAdminMkts, (err) => { if (err) throw err; });
  const adminMktNames = (resAdminMkts.data?.data?.markets || []).map((m) => m.name);
  console.log(`  Market in Admin List: ${adminMktNames.includes(testMktName)}`);
  if (!adminMktNames.includes(testMktName)) throw new Error('New market missing from admin list');

  const resPubMkts = mockRes();
  await listPublicMarkets({}, resPubMkts, (err) => { if (err) throw err; });
  const pubMktNames = resPubMkts.data?.data?.marketNames || [];
  console.log(`  Market in Public List: ${pubMktNames.includes(testMktName)}`);
  if (!pubMktNames.includes(testMktName)) throw new Error('New market missing from public list');

  // 4. Test Vendor Approval with Market & Category Assignment
  console.log('\n✔ Step 4: Testing Vendor Registration Approval with Market + Category Selection');
  const testMobile = `${Math.floor(1000000000 + Math.random() * 9000000000)}`;
  const testVendor = await Vendor.create({
    shopId: `SHOP_TEST_${Date.now()}`,
    shopName: 'Test Automation Shop',
    ownerName: 'Test Owner',
    mobile: testMobile,
    passwordHash: '$2a$10$abcdefghijklmnopqrstuu',
    category: 'Submitted Cat',
    market: 'Submitted Market',
    status: 'pending',
  });

  const reqApprove = {
    params: { id: testVendor._id.toString() },
    admin: { _id: '507f1f77bcf86cd799439011' },
    body: {
      market: testMktName,
      category: testCatName,
    },
  };
  const resApprove = mockRes();
  await approveVendor(reqApprove, resApprove, (err) => { if (err) throw err; });
  console.log(`  Vendor Approval Response Status: ${resApprove.statusCode}`);
  if (!resApprove.data?.success) throw new Error('Vendor approval failed');

  const approvedVendor = await Vendor.findById(testVendor._id);
  console.log(`  Approved Vendor Status: ${approvedVendor.status}`);
  console.log(`  Approved Vendor Assigned Category: "${approvedVendor.category}" (Expected: "${testCatName}")`);
  console.log(`  Approved Vendor Assigned Market: "${approvedVendor.market}" (Expected: "${testMktName}")`);
  if (approvedVendor.status !== 'active') throw new Error('Approved vendor status is not active');
  if (approvedVendor.category !== testCatName) throw new Error('Approved vendor category mismatch');
  if (approvedVendor.market !== testMktName) throw new Error('Approved vendor market mismatch');

  // 5. Test Individual Vendor Profile Update (Re-assigning Category & Market)
  console.log('\n✔ Step 5: Testing Individual Vendor Profile Re-assignment');
  const updateCatName = `ReassignCat_${Date.now()}`;
  const updateMktName = `ReassignMkt_${Date.now()}`;

  const reqProfileUpdate = {
    params: { id: testVendor._id.toString() },
    body: {
      category: updateCatName,
      market: updateMktName,
    },
  };
  const resProfileUpdate = mockRes();
  await updateVendorProfileForAdmin(reqProfileUpdate, resProfileUpdate, (err) => { if (err) throw err; });
  console.log(`  Profile Update Status: ${resProfileUpdate.statusCode}`);
  if (!resProfileUpdate.data?.success) throw new Error('Profile update failed');

  const updatedVendor = await Vendor.findById(testVendor._id);
  console.log(`  Updated Vendor Category: "${updatedVendor.category}" (Expected: "${updateCatName}")`);
  console.log(`  Updated Vendor Market: "${updatedVendor.market}" (Expected: "${updateMktName}")`);
  if (updatedVendor.category !== updateCatName) throw new Error('Profile category update failed');
  if (updatedVendor.market !== updateMktName) throw new Error('Profile market update failed');

  // Cleanup test documents
  console.log('\n✔ Step 6: Cleaning up test documents');
  await MarketplaceCategory.deleteOne({ name: testCatName });
  await MarketplaceMarket.deleteOne({ name: testMktName });
  await Vendor.deleteOne({ _id: testVendor._id });
  console.log('  Test cleanup complete.');

  console.log('\n🎉 ALL END-TO-END FLOW VERIFICATION TESTS PASSED SUCCESSFULLY!');
  await disconnectDb();
}

runTest().catch((err) => {
  console.error('\n❌ TEST FAILED:', err);
  process.exit(1);
});
