const { connectDb, disconnectDb } = require('./config/db');
const Vendor = require('./models/Vendor');
const Product = require('./models/Product');
const ProductCategory = require('./models/ProductCategory');

async function testSizeVerification() {
  console.log('--- Starting Size & Quantity System Verification ---');
  await connectDb();

  try {
    const vendor = await Vendor.findOne({ shopId: 'SHOP_LKN_001' }) || await Vendor.findOne();
    if (!vendor) {
      console.error('❌ No vendor found in database.');
      process.exit(1);
    }
    console.log(`✔ Found Vendor: ${vendor.shopName} (${vendor._id})`);

    let category = await ProductCategory.findOne({ vendorId: vendor._id });
    if (!category) {
      category = await ProductCategory.create({
        vendorId: vendor._id,
        name: 'Cotton Kurtas',
        sortOrder: 0,
      });
    }
    console.log(`✔ Found/Created Category: ${category.name}`);

    // Create product with sizes and sizeQuantities
    const testProduct = await Product.create({
      vendorId: vendor._id,
      categoryId: category._id,
      categoryName: category.name,
      name: 'Verification Designer Chikan Kurta',
      price: 1500,
      minPrice: 1200,
      maxPrice: 1800,
      description: 'Test product for size & low stock verification',
      details: 'Apparel | 100% Cotton',
      availableSizes: ['S', 'M', 'L', 'XL'],
      sizeQuantities: {
        'S': 3,   // Low stock (< 5)
        'M': 12,  // Normal stock
        'L': 4,   // Low stock (< 5)
        'XL': 0,  // Out of stock
      },
      stockLeft: 19,
      inStock: true,
      isActive: true,
    });

    console.log(`✔ Test Product Created ID: ${testProduct._id}`);

    // Fetch and check toPublicJSON() output
    const fetched = await Product.findById(testProduct._id);
    const publicData = fetched.toPublicJSON();

    console.log('\n--- Checking Public JSON Payload ---');
    console.log('Name:', publicData.name);
    console.log('Available Sizes:', publicData.availableSizes);
    console.log('Size Quantities:', publicData.sizeQuantities);
    console.log('Stock Left:', publicData.stockLeft);

    // Verifications
    let passed = true;
    if (!Array.isArray(publicData.availableSizes) || publicData.availableSizes.length !== 4) {
      console.error('❌ FAIL: availableSizes array incorrect');
      passed = false;
    }
    if (!publicData.sizeQuantities || publicData.sizeQuantities['S'] !== 3 || publicData.sizeQuantities['XL'] !== 0) {
      console.error('❌ FAIL: sizeQuantities object incorrect');
      passed = false;
    }
    if (publicData.stockLeft !== 19) {
      console.error('❌ FAIL: stockLeft total mismatch');
      passed = false;
    }

    if (passed) {
      console.log('\n🎉 ALL BACKEND SCHEMA & PAYLOAD VERIFICATIONS PASSED SUCCESSFULLY!');
    }

    // Clean up
    await testProduct.deleteOne();
    console.log('✔ Cleanup completed.');
  } catch (err) {
    console.error('❌ Error during verification:', err);
  } finally {
    await disconnectDb();
  }
}

testSizeVerification();
