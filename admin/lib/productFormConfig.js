/** Mirrors locolo_vendors add_product_form_config.dart */

export const PRODUCT_FORM_PROFILES = {
  apparel: 'apparel',
  jewelry: 'jewelry',
  decorative: 'decorative',
  toysGifts: 'toysGifts',
};

export const BUSINESS_CATEGORY = {
  chikan: 'Chikan & Embroidery',
  womensClothing: "Women's Clothing",
  jewelry: 'Artificial Jewelry & Accessories',
  decorative: 'Decorative Items',
  toysGifts: 'Toys & Gift Shop',
};

export function productFormProfileForShop(shopCategory = '') {
  switch (String(shopCategory || '').trim()) {
    case BUSINESS_CATEGORY.chikan:
    case BUSINESS_CATEGORY.womensClothing:
      return PRODUCT_FORM_PROFILES.apparel;
    case BUSINESS_CATEGORY.jewelry:
      return PRODUCT_FORM_PROFILES.jewelry;
    case BUSINESS_CATEGORY.decorative:
      return PRODUCT_FORM_PROFILES.decorative;
    case BUSINESS_CATEGORY.toysGifts:
      return PRODUCT_FORM_PROFILES.toysGifts;
    default:
      return PRODUCT_FORM_PROFILES.apparel;
  }
}

export const APPAREL_TYPES = ['Mens', 'Womens', 'Kids', 'Unisex'];

export const JEWELRY_TYPES = [
  'Necklace',
  'Earrings',
  'Bangles',
  'Rings',
  'Jewelry Set',
  'Other',
];

export const JEWELRY_OCCASIONS = [
  'Daily Wear',
  'Festive',
  'Wedding',
  'Party',
  'Other',
];

export const DECOR_ITEM_TYPES = [
  'Wall Art',
  'Showpiece',
  'Lamp',
  'Vase',
  'Festive Decor',
  'Other',
];

export const DECOR_MATERIALS = [
  'Wood',
  'Metal',
  'Ceramic',
  'Fabric',
  'Mixed',
  'Other',
];

export const TOY_GIFT_TYPES = [
  'Toy',
  'Game',
  'Gift Hamper',
  'Souvenir',
  'Return Gift',
  'Other',
];

export const TOY_AGE_GROUPS = [
  '0-3 years',
  '3-6 years',
  '6-12 years',
  '12+ years',
  'All Ages',
];

export const TOY_OCCASIONS = [
  'Birthday',
  'Festival',
  'Return Gift',
  'General',
  'Other',
];

export function productDetailsSectionTitle(profile) {
  switch (profile) {
    case PRODUCT_FORM_PROFILES.jewelry:
      return 'Jewelry details';
    case PRODUCT_FORM_PROFILES.decorative:
      return 'Decor details';
    case PRODUCT_FORM_PROFILES.toysGifts:
      return 'Toy / gift details';
    default:
      return 'Apparel details';
  }
}

export function productNameHint(profile) {
  switch (profile) {
    case PRODUCT_FORM_PROFILES.jewelry:
      return 'e.g. Kundan necklace set';
    case PRODUCT_FORM_PROFILES.decorative:
      return 'e.g. Brass wall hanging';
    case PRODUCT_FORM_PROFILES.toysGifts:
      return 'e.g. Soft toy gift pack';
    default:
      return 'e.g. Chikan kurta';
  }
}

export function productDescriptionHint(profile) {
  switch (profile) {
    case PRODUCT_FORM_PROFILES.jewelry:
      return 'Finish, plating, set pieces, care notes…';
    case PRODUCT_FORM_PROFILES.decorative:
      return 'Style, placement, care notes…';
    case PRODUCT_FORM_PROFILES.toysGifts:
      return 'Contents, safety notes, packaging…';
    default:
      return 'Fabric, embroidery, fit, care…';
  }
}

function token(value, fallback) {
  const trimmed = String(value || '').trim();
  return trimmed || fallback;
}

export function buildProductDetailsLine(profile, fields = {}) {
  switch (profile) {
    case PRODUCT_FORM_PROFILES.jewelry:
      return [
        token(fields.jewelryType, 'Jewelry'),
        token(fields.material, 'Mixed'),
        token(fields.jewelryOccasion, 'General'),
        token(fields.finish, 'Standard'),
      ].join(' • ');
    case PRODUCT_FORM_PROFILES.decorative:
      return [
        token(fields.decorType, 'Decor'),
        token(fields.decorMaterial || fields.material, 'Mixed'),
        token(fields.dimensions, 'Standard'),
        token(fields.theme, 'Classic'),
      ].join(' • ');
    case PRODUCT_FORM_PROFILES.toysGifts:
      return [
        token(fields.toyType, 'Gift'),
        token(fields.ageGroup, 'All Ages'),
        token(fields.material || fields.toyMaterial, 'Mixed'),
        token(fields.toyOccasion, 'General'),
      ].join(' • ');
    default:
      return [
        token(fields.apparelType, 'General'),
        token(fields.size, 'OS'),
        token(fields.color, 'Standard'),
      ].join(' • ');
  }
}

/** Best-effort parse of stored details string back into form fields. */
export function parseProductDetails(profile, details = '') {
  const parts = String(details || '')
    .split('•')
    .map((part) => part.trim())
    .filter(Boolean);

  const empty = {
    apparelType: '',
    size: '',
    color: '',
    jewelryType: '',
    material: '',
    jewelryOccasion: '',
    finish: '',
    decorType: '',
    decorMaterial: '',
    dimensions: '',
    theme: '',
    toyType: '',
    ageGroup: '',
    toyMaterial: '',
    toyOccasion: '',
  };

  if (!parts.length) return empty;

  switch (profile) {
    case PRODUCT_FORM_PROFILES.jewelry:
      return {
        ...empty,
        jewelryType: parts[0] || '',
        material: parts[1] || '',
        jewelryOccasion: parts[2] || '',
        finish: parts[3] || '',
      };
    case PRODUCT_FORM_PROFILES.decorative:
      return {
        ...empty,
        decorType: parts[0] || '',
        decorMaterial: parts[1] || '',
        dimensions: parts[2] || '',
        theme: parts[3] || '',
      };
    case PRODUCT_FORM_PROFILES.toysGifts:
      return {
        ...empty,
        toyType: parts[0] || '',
        ageGroup: parts[1] || '',
        material: parts[2] || '',
        toyMaterial: parts[2] || '',
        toyOccasion: parts[3] || '',
      };
    default:
      return {
        ...empty,
        apparelType: parts[0] || '',
        size: parts[1] || '',
        color: parts[2] || '',
      };
  }
}

export function emptyProductDetailFields() {
  return parseProductDetails(PRODUCT_FORM_PROFILES.apparel, '');
}
