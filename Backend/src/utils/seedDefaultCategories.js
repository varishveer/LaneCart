const MarketplaceCategory = require('../models/MarketplaceCategory');

const DEFAULT_CATEGORIES = [
  { name: 'Chikan & Embroidery', icon: 'checkroom', sortOrder: 1 },
  { name: 'Artificial Jewelry & Accessories', icon: 'diamond', sortOrder: 2 },
  { name: 'Decorative Items', icon: 'decorations', sortOrder: 3 },
  { name: 'Toys & Gift Shop', icon: 'card_giftcard', sortOrder: 4 },
  { name: "Women's Clothing", icon: 'woman', sortOrder: 5 },
];

async function seedDefaultCategories() {
  try {
    const count = await MarketplaceCategory.countDocuments();
    if (count === 0) {
      console.log('Seeding default marketplace categories...');
      for (const item of DEFAULT_CATEGORIES) {
        await MarketplaceCategory.create({
          ...item,
          slug: item.name.toLowerCase().replace(/[^a-z0-9]+/g, '-'),
          isActive: true,
        });
      }
      console.log('Default categories seeded successfully.');
    }
  } catch (error) {
    console.error('Failed to seed default categories:', error.message);
  }
}

module.exports = { seedDefaultCategories, DEFAULT_CATEGORIES };
