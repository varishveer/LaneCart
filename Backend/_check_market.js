require('dotenv').config();
const mongoose = require('mongoose');

(async () => {
  await mongoose.connect(process.env.MONGODB_URI);
  const db = mongoose.connection.db;
  const by = await db
    .collection('vendors')
    .aggregate([
      { $match: { status: 'active' } },
      { $group: { _id: '$market', n: { $sum: 1 } } },
    ])
    .toArray();
  const sample = await db
    .collection('vendors')
    .find({ status: 'active' })
    .project({
      shopName: 1,
      market: 1,
      subscriptionActive: 1,
      subscriptionPlan: 1,
      billingMode: 1,
      unitsSold: 1,
      completedOrdersCount: 1,
    })
    .limit(8)
    .toArray();
  console.log(JSON.stringify({ by, sample }, null, 2));
  await mongoose.disconnect();
})().catch((e) => {
  console.error(e);
  process.exit(1);
});
