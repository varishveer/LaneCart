const { connectDb, disconnectDb } = require('./config/db');
const Vendor = require('./models/Vendor');
const Product = require('./models/Product');
const ProductCategory = require('./models/ProductCategory');
const { listMarketplaceProducts } = require('../Customers Backend/src/services/marketplace.service');

async function testComprehensiveSearch() {
  console.log('--- Testing Comprehensive Search Queries & Sync ---');
  await connectDb();

  try {
    const vendor = await Vendor.findOne({ shopId: 'SHOP_LKN_001' }) || await Vendor.findOne();
    let category = await ProductCategory.findOne({ vendorId: vendor._id });

    const newProduct = await Product.create({
      vendorId: vendor._id,
      categoryId: category._id,
      categoryName: category.name,
      name: `Authentic Royal Lucknowi Chikankari Kurta ${Date.now()}`,
      price: 2500,
      minPrice: 2000,
      maxPrice: 3000,
      description: 'Handcrafted pure cotton Georgette Chikankari Kurta with fine embroidery',
      details: 'Apparel | Cotton',
      availableSizes: ['S', 'M', 'L', 'XL'],
      sizeQuantities: { 'S': 2, 'M': 8, 'L': 5, 'XL': 1 },
      stockLeft: 16,
      inStock: true,
      isActive: true,
    });

    console.log(`✔ Created Product: "${newProduct.name}"`);

    const queriesToTest = [
      'kurta',
      'chikankari',
      'cotton',
      'royal',
      'XL',
      'Royal Chikan Emporium',
      'lucknowi',
    ];

    let allPassed = true;
    for (const q of queriesToTest) {
      const results = await listMarketplaceProducts({ market: 'All', q });
      const found = results.find(p => String(p.id) === String(newProduct._id));
      if (found) {
        console.log(`  ✔ Search query "${q}": FOUND (${results.length} total matching items)`);
      } else {
        console.error(`  ❌ Search query "${q}": NOT FOUND`);
        allPassed = false;
      }
    }

    if (allPassed) {
      console.log('\n🎉 ALL SEARCH ACTION & PRODUCT SYNC TESTS PASSED SUCCESSFULLY!');
    }

    await newProduct.deleteOne();
    console.log('✔ Cleanup completed.');
  } catch (err) {
    console.error('Error during search test:', err);
  } finally {
    await disconnectDb();
  }
}

testComprehensiveSearch();
