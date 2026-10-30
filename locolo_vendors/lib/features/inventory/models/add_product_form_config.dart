import '../../../core/l10n/app_strings.dart';

/// Product add-form layout keyed by the vendor's **business** category (shop type).
enum AddProductFormProfile {
  apparel,
  jewelry,
  decorative,
  toysGifts,
}

const businessCategoryChikan = 'Chikan & Embroidery';
const businessCategoryWomensClothing = "Women's Clothing";
const businessCategoryJewelry = 'Artificial Jewelry & Accessories';
const businessCategoryDecorative = 'Decorative Items';
const businessCategoryToysGifts = 'Toys & Gift Shop';

AddProductFormProfile addProductProfileForShop(String shopCategory) {
  switch (shopCategory.trim()) {
    case businessCategoryChikan:
    case businessCategoryWomensClothing:
      return AddProductFormProfile.apparel;
    case businessCategoryJewelry:
      return AddProductFormProfile.jewelry;
    case businessCategoryDecorative:
      return AddProductFormProfile.decorative;
    case businessCategoryToysGifts:
      return AddProductFormProfile.toysGifts;
    default:
      return AddProductFormProfile.apparel;
  }
}

String addProductHeroSubtitle(AddProductFormProfile profile, AppStrings s) {
  return switch (profile) {
    AddProductFormProfile.apparel => s.apparelHeroSubtitle,
    AddProductFormProfile.jewelry => s.jewelryHeroSubtitle,
    AddProductFormProfile.decorative => s.decorativeHeroSubtitle,
    AddProductFormProfile.toysGifts => s.toysGiftsHeroSubtitle,
  };
}

String addProductNameHint(AddProductFormProfile profile, AppStrings s) {
  return switch (profile) {
    AddProductFormProfile.apparel => s.apparelNameHint,
    AddProductFormProfile.jewelry => s.jewelryNameHint,
    AddProductFormProfile.decorative => s.decorativeNameHint,
    AddProductFormProfile.toysGifts => s.toysGiftsNameHint,
  };
}

String addProductDescriptionHint(AddProductFormProfile profile, AppStrings s) {
  return switch (profile) {
    AddProductFormProfile.apparel => s.apparelDescriptionHint,
    AddProductFormProfile.jewelry => s.jewelryDescriptionHint,
    AddProductFormProfile.decorative => s.decorativeDescriptionHint,
    AddProductFormProfile.toysGifts => s.toysGiftsDescriptionHint,
  };
}

List<String> defaultInventoryCategories(AddProductFormProfile profile) {
  return switch (profile) {
    AddProductFormProfile.apparel => [
      'Kurtas',
      'Sarees',
      'Suits',
      'Dupattas',
      'Fabrics',
      'Others',
    ],
    AddProductFormProfile.jewelry => [
      'Necklaces',
      'Earrings',
      'Bangles',
      'Rings',
      'Jewelry Sets',
      'Others',
    ],
    AddProductFormProfile.decorative => [
      'Wall Decor',
      'Showpieces',
      'Lamps',
      'Vases',
      'Festive Decor',
      'Others',
    ],
    AddProductFormProfile.toysGifts => [
      'Toys',
      'Games',
      'Gift Hampers',
      'Souvenirs',
      'Return Gifts',
      'Others',
    ],
  };
}

String productDetailsSectionTitle(AddProductFormProfile profile, AppStrings s) {
  return switch (profile) {
    AddProductFormProfile.apparel => s.apparelDetailsTitle,
    AddProductFormProfile.jewelry => s.jewelryDetailsTitle,
    AddProductFormProfile.decorative => s.decorDetailsTitle,
    AddProductFormProfile.toysGifts => s.toyGiftDetailsTitle,
  };
}

// --- Apparel (Chikan & Embroidery + Women's Clothing) ---

const apparelTypes = ['Mens', 'Womens', 'Kids', 'Unisex'];

// --- Jewelry ---

const jewelryTypes = [
  'Necklace',
  'Earrings',
  'Bangles',
  'Rings',
  'Jewelry Set',
  'Other',
];

const jewelryOccasions = ['Daily Wear', 'Festive', 'Wedding', 'Party', 'Other'];

// --- Decorative ---

const decorItemTypes = [
  'Wall Art',
  'Showpiece',
  'Lamp',
  'Vase',
  'Festive Decor',
  'Other',
];

const decorMaterials = ['Wood', 'Metal', 'Ceramic', 'Fabric', 'Mixed', 'Other'];

// --- Toys & Gifts ---

const toyGiftTypes = [
  'Toy',
  'Game',
  'Gift Hamper',
  'Souvenir',
  'Return Gift',
  'Other',
];

const toyAgeGroups = ['0-3 years', '3-6 years', '6-12 years', '12+ years', 'All Ages'];

const toyOccasions = [
  'Birthday',
  'Festival',
  'Return Gift',
  'General',
  'Other',
];

String buildProductDetailsLine({
  required AddProductFormProfile profile,
  required AppStrings s,
  String? apparelType,
  String? size,
  String? color,
  String? jewelryType,
  String? jewelryMaterial,
  String? jewelryOccasion,
  String? jewelryFinish,
  String? decorType,
  String? decorMaterial,
  String? decorDimensions,
  String? decorTheme,
  String? toyType,
  String? toyAgeGroup,
  String? toyMaterial,
  String? toyOccasion,
}) {
  String token(String? value, String fallbackKey) {
    final trimmed = value?.trim() ?? '';
    return s.detailsToken(trimmed.isEmpty ? fallbackKey : trimmed);
  }

  return switch (profile) {
    AddProductFormProfile.apparel =>
      '${token(apparelType, 'General')} • ${token(size, 'OS')} • ${token(color, 'Standard')}',
    AddProductFormProfile.jewelry =>
      '${token(jewelryType, 'Jewelry')} • ${token(jewelryMaterial, 'Mixed')} • ${token(jewelryOccasion, 'General')} • ${token(jewelryFinish, 'Standard')}',
    AddProductFormProfile.decorative =>
      '${token(decorType, 'Decor')} • ${token(decorMaterial, 'Mixed')} • ${token(decorDimensions, 'Standard')} • ${token(decorTheme, 'Classic')}',
    AddProductFormProfile.toysGifts =>
      '${token(toyType, 'Gift')} • ${token(toyAgeGroup, 'All Ages')} • ${token(toyMaterial, 'Mixed')} • ${token(toyOccasion, 'General')}',
  };
}
