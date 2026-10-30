const { connectDb, disconnectDb } = require('./config/db');
const Vendor = require('./models/Vendor');
const Product = require('./models/Product');
const ProductCategory = require('./models/ProductCategory');
const CartOrder = require('../Customers Backend/src/models/CartOrder');
const { submitProductReview, getProductReviews } = require('../Customers Backend/src/services/review.service');

async function testReviewSystem() {
  console.log('--- Testing Product Review & Verified Purchase System ---');
  await connectDb();

  try {
    const vendor = await Vendor.findOne({ shopId: 'SHOP_LKN_001' }) || await Vendor.findOne();
    let category = await ProductCategory.findOne({ vendorId: vendor._id });

    const newProduct = await Product.create({
      vendorId: vendor._id,
      categoryId: category._id,
      categoryName: category.name,
      name: `Test Embroidered Kurta ${Date.now()}`,
      price: 1800,
      description: 'Fine Chikankari Embroidery',
      stockLeft: 10,
      inStock: true,
      isActive: true,
    });

    console.log(`✔ Created Product: "${newProduct.name}" (ID: ${newProduct._id})`);

    const orderNumber = `LC-REV-${Date.now()}`;
    const testDeviceId = `DEV_TEST_${Date.now()}`;

    const testOrder = await CartOrder.create({
      orderNumber,
      deviceId: testDeviceId,
      customerName: 'Ayush Sharma',
      customerMobile: '9876543210',
      items: [
        {
          productId: newProduct._id.toString(),
          vendorId: vendor._id.toString(),
          shopName: vendor.shopName,
          name: newProduct.name,
          price: 1800,
          quantity: 1,
          lineTotal: 1800,
        },
      ],
      subtotal: 1800,
      totalAmount: 1800,
      itemCount: 1,
      status: 'delivered',
    });

    console.log(`✔ Created Verified Purchase Order: "${testOrder.orderNumber}"`);

    // Test 1: Verified Buyer Submits Review
    const reviewResult = await submitProductReview({
      productId: newProduct._id.toString(),
      orderId: testOrder.orderNumber,
      deviceId: testDeviceId,
      rating: 5,
      comment: 'Awesome quality! Soft cotton and beautiful Chikankari work.',
      customerName: 'Ayush Sharma',
    });

    console.log(`✔ Verified Review Submitted: Rating = ${reviewResult.review.rating} Stars, Average Rating = ${reviewResult.averageRating}`);

    // Test 2: Unverified Buyer Attempts Review (Should Fail with 403)
    let unverifiedBlocked = false;
    try {
      await submitProductReview({
        productId: newProduct._id.toString(),
        orderId: 'FAKE_ORDER_9999',
        deviceId: 'FAKE_UNVERIFIED_DEVICE',
        rating: 1,
        comment: 'Spam review',
        customerName: 'Fake User',
      });
    } catch (err) {
      if (err.statusCode === 403 || err.message.includes('purchased')) {
        unverifiedBlocked = true;
        console.log(`✔ Unverified Review Blocked Correctly: "${err.message}"`);
      }
    }

    if (!unverifiedBlocked) {
      console.error('❌ Failed: Unverified review was NOT blocked!');
    }

    // Test 3: Fetch Product Reviews
    const reviewsData = await getProductReviews(newProduct._id.toString());
    console.log(`✔ Fetched Product Reviews: Avg = ${reviewsData.averageRating} ★, Total Reviews = ${reviewsData.reviewCount}`);
    console.log(`  Comment: "${reviewsData.reviews[0]?.comment}" (By ${reviewsData.reviews[0]?.customerName})`);

    if (reviewsData.reviewCount === 1 && unverifiedBlocked) {
      console.log('\n🎉 ALL PRODUCT REVIEW & VERIFIED PURCHASE TESTS PASSED!');
    }

    // Cleanup
    await newProduct.deleteOne();
    await testOrder.deleteOne();
    console.log('✔ Cleanup completed.');
  } catch (err) {
    console.error('Error during review system test:', err);
  } finally {
    await disconnectDb();
  }
}

testReviewSystem();
