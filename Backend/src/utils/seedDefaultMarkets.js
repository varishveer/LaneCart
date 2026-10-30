const MarketplaceMarket = require('../models/MarketplaceMarket');

const DEFAULT_MARKETS = [
  { name: 'Aminabad', city: 'Lucknow', sortOrder: 1 },
  { name: 'Hazratganj', city: 'Lucknow', sortOrder: 2 },
  { name: 'Chowk', city: 'Lucknow', sortOrder: 3 },
  { name: 'Alambagh', city: 'Lucknow', sortOrder: 4 },
  { name: 'Gomti Nagar', city: 'Lucknow', sortOrder: 5 },
  { name: 'Charbagh', city: 'Lucknow', sortOrder: 6 },
  { name: 'Indira Nagar', city: 'Lucknow', sortOrder: 7 },
  { name: 'Mahanagar', city: 'Lucknow', sortOrder: 8 },
  { name: 'Aliganj', city: 'Lucknow', sortOrder: 9 },
];

async function seedDefaultMarkets() {
  try {
    const count = await MarketplaceMarket.countDocuments();
    if (count === 0) {
      console.log('Seeding default marketplace market locations...');
      for (const item of DEFAULT_MARKETS) {
        await MarketplaceMarket.create({
          ...item,
          slug: item.name.toLowerCase().replace(/[^a-z0-9]+/g, '-'),
          isActive: true,
        });
      }
      console.log('Default market locations seeded successfully.');
    }
  } catch (error) {
    console.error('Failed to seed default market locations:', error.message);
  }
}

module.exports = { seedDefaultMarkets, DEFAULT_MARKETS };
