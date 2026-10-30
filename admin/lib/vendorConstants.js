export const SHOP_CATEGORIES = [
  'Chikan & Embroidery',
  'Artificial Jewelry & Accessories',
  'Decorative Items',
  'Toys & Gift Shop',
  "Women's Clothing",
];

export const MARKETS = [
  'Aminabad',
  'Hazratganj',
  'Chowk',
  'Alambagh',
  'Gomti Nagar',
  'Charbagh',
  'Indira Nagar',
  'Mahanagar',
  'Aliganj',
];

export function planLabel(plan) {
  if (plan === 'basic') return 'Basic';
  if (plan === 'gold') return 'Gold';
  return 'Standard';
}

export function statusBadgeClass(status) {
  if (status === 'active' || status === 'approved') return 'badge badge-approved';
  if (status === 'pending') return 'badge badge-pending';
  return 'badge badge-rejected';
}
