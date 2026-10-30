'use client';

import Link from 'next/link';
import AdminShell from '@/components/AdminShell';
import PremiumButton from '@/components/ui/PremiumButton';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';

const ORDER_STEPS = [
  {
    title: '1. New cart order',
    body: 'Open Cart orders. Fresh orders show as placed. Check customer, mobile, address, items, and shops.',
    href: '/cart-orders',
    cta: 'Cart orders',
  },
  {
    title: '2. Payment check',
    body: 'COD → collect on delivery. UPI → verify on UPI payments / order Pay status. Mark paid only after money is confirmed. Mark failed if not received (order cancels + stock restores).',
    href: '/upi-payments',
    cta: 'UPI payments',
  },
  {
    title: '3. Send to vendor',
    body: 'On the cart order card, Send to vendor — routes by product vendorId into the vendor app. Multi-shop: per-shop buttons or Send to all. UPI pending → mark Paid first.',
    href: '/cart-orders',
    cta: 'Cart orders',
  },
  {
    title: '4. Packing → rider',
    body: 'Packing starts → confirming. Handed to rider → out_for_delivery (opens Delivery app for online riders). Done → delivered. Cancel only with a clear customer-facing reason.',
    href: '/cart-orders',
    cta: 'Update statuses',
  },
  {
    title: '5. Delivery ops + proof',
    body: 'Track live jobs on Delivery orders. Fallback: assign rider or open-offer. After drop, rider uploads delivery / door-payment proof — view photos + map on Cart orders and Delivery orders (read-only; no reject/retake). Settlements: Rider collections. Rider password reset & suspend: Rider Details → Account.',
    href: '/delivery-orders',
    cta: 'Delivery orders',
  },
  {
    title: '6. Return / exchange (30 min)',
    body: 'After delivery, customer can request only within 30 minutes for damaged items. Exchange if same shop has stock; else return + refund. Approve on Returns; vendor finishes Return (UPI) or Exchange steps.',
    href: '/returns',
    cta: 'Returns',
  },
];

const DAILY_OPS = [
  {
    title: 'Vendors',
    body: 'Approve New registrations, then Vendor management → Open (catalog, orders, earnings, profile). Catalog: min / avg / max prices for customers; Original price is admin-only (Org price column). Shop sales: Transactions → Vendor earnings, or the Earnings tab on a shop.',
    links: [
      { label: 'New registrations', href: '/vendors/registrations' },
      { label: 'Vendor management', href: '/vendors/manage' },
      { label: 'Vendor earnings', href: '/vendors/earnings' },
      { label: 'Subscriptions', href: '/vendors/subscriptions' },
    ],
  },
  {
    title: 'Riders',
    body: 'Approve New registrations. All riders → Open: Overview + editable Personal / KYC / Vehicle / Bank & UPI (Save details), plus Account (password reset, suspend). Collections & payout: Transactions → Rider collections — not under Riders nav.',
    links: [
      { label: 'New registrations', href: '/riders/registrations' },
      { label: 'All riders', href: '/riders/manage' },
      { label: 'Delivery orders', href: '/delivery-orders' },
      { label: 'Rider collections', href: '/delivery-earnings' },
    ],
  },
  {
    title: 'Customers',
    body: 'Marketplace (visible shops + top purchased). Password resets: set new password or reject. Support: save notes / resolve tickets.',
    links: [
      { label: 'Marketplace', href: '/marketplace' },
      { label: 'Password resets', href: '/password-resets' },
      { label: 'Support', href: '/support' },
    ],
  },
];

const FEATURE_RULES = [
  {
    title: 'Delivery proof (view only)',
    body: 'On Cart orders and Delivery orders, open the delivery / door-payment proof viewer when photos exist or the order is delivered. Zoom, prev/next, and map link are allowed. Do not ask riders to retake from admin — there is no reject/retake control by design.',
    href: '/delivery-orders',
    cta: 'Delivery orders',
  },
  {
    title: 'Rider profile edit (KYC / bank / vehicle)',
    body: 'Rider Details → edit Personal, KYC, Vehicle, and Bank & UPI, then Save details. Use this to fix wrong account numbers, vehicle numbers, or ID fields without rejecting the rider. Unsaved edits are kept across auto-refresh until you Save or Reset.',
    href: '/riders/manage',
    cta: 'All riders',
  },
  {
    title: 'Vendor earnings (admin)',
    body: 'Transactions → Vendor earnings shows per-shop sales (today / week / month / all). Filter With sales vs All shops. Each vendor profile also has an Earnings tab. Figures are admin-only operational totals — not a customer-facing payout screen.',
    href: '/vendors/earnings',
    cta: 'Vendor earnings',
  },
  {
    title: 'Original price (admin-only catalog)',
    body: 'Vendor management → Open shop → Catalog. Product form has Original price next to min / average / max. Inventory table shows Org price. This is your internal cost/actual note — never shown in customer or vendor apps. Empty field clears it.',
    href: '/vendors/manage',
    cta: 'Vendor management',
  },
  {
    title: 'Product photos',
    body: 'Catalog photos serve from Backend/uploads. If a row shows Missing instead of a thumbnail, the file is gone from disk — re-upload from the product edit form. Do not rely on old JSON error links for /uploads paths.',
    href: '/vendors/manage',
    cta: 'Vendor management',
  },
];

const QUICK = [
  { label: 'Cart orders', href: '/cart-orders' },
  { label: 'UPI payments', href: '/upi-payments' },
  { label: 'Returns', href: '/returns' },
  { label: 'Delivery orders', href: '/delivery-orders' },
  { label: 'Rider collections', href: '/delivery-earnings' },
  { label: 'Vendor earnings', href: '/vendors/earnings' },
  { label: 'Coupons', href: '/coupons' },
  { label: 'Vendor registrations', href: '/vendors/registrations' },
  { label: 'Vendor management', href: '/vendors/manage' },
  { label: 'All riders', href: '/riders/manage' },
  { label: 'Marketplace', href: '/marketplace' },
  { label: 'Password resets', href: '/password-resets' },
  { label: 'Support', href: '/support' },
];

export default function OpsPlaybookPage() {
  return (
    <AdminShell>
      <div className="vendor-manage-page">
        <StaggeredEntrance index={0}>
          <div className="vendor-manage-summary">
            <div className="vendor-manage-summary-card is-primary">
              <span>Soft launch</span>
              <strong>Ops checklist</strong>
            </div>
            <div className="vendor-manage-summary-card">
              <span>Order path</span>
              <strong>6 steps</strong>
            </div>
            <div className="vendor-manage-summary-card">
              <span>Features</span>
              <strong>Proof · KYC · Earnings</strong>
            </div>
            <div className="vendor-manage-summary-card">
              <span>Rule</span>
              <strong>Admin-led assign</strong>
            </div>
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={1}>
          <div className="table-card" style={{ padding: 20, marginBottom: 16 }}>
            <strong style={{ display: 'block', marginBottom: 8 }}>
              Soft-launch rule
            </strong>
            <p className="muted" style={{ margin: 0, lineHeight: 1.55 }}>
              Customer → vendor fulfillment is admin-led. Keep Cart orders + UPI
              payments open in peak hours. Empty lists usually mean the backend
              is down — not always a data problem.
            </p>
            <div style={{ marginTop: 14 }}>
              <Link href="/cart-orders">
                <PremiumButton label="Go to cart orders" compact showArrow />
              </Link>
            </div>
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={2}>
          <h2 className="vendor-manage-section-title">Daily order flow</h2>
          <div style={{ display: 'grid', gap: 12, marginBottom: 20 }}>
            {ORDER_STEPS.map((step) => (
              <div key={step.title} className="table-card" style={{ padding: 18 }}>
                <strong style={{ display: 'block', marginBottom: 6 }}>
                  {step.title}
                </strong>
                <p className="muted" style={{ margin: '0 0 12px', lineHeight: 1.55 }}>
                  {step.body}
                </p>
                <Link href={step.href} className="btn btn-ghost btn-compact">
                  {step.cta}
                </Link>
              </div>
            ))}
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={3}>
          <h2 className="vendor-manage-section-title">Other daily ops</h2>
          <div style={{ display: 'grid', gap: 12, marginBottom: 20 }}>
            {DAILY_OPS.map((block) => (
              <div key={block.title} className="table-card" style={{ padding: 18 }}>
                <strong style={{ display: 'block', marginBottom: 6 }}>
                  {block.title}
                </strong>
                <p className="muted" style={{ margin: '0 0 12px', lineHeight: 1.55 }}>
                  {block.body}
                </p>
                <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8 }}>
                  {block.links.map((link) => (
                    <Link
                      key={link.href}
                      href={link.href}
                      className="btn btn-ghost btn-compact"
                    >
                      {link.label}
                    </Link>
                  ))}
                </div>
              </div>
            ))}
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={4}>
          <h2 className="vendor-manage-section-title">
            New admin features & rules
          </h2>
          <div style={{ display: 'grid', gap: 12, marginBottom: 20 }}>
            {FEATURE_RULES.map((item) => (
              <div key={item.title} className="table-card" style={{ padding: 18 }}>
                <strong style={{ display: 'block', marginBottom: 6 }}>
                  {item.title}
                </strong>
                <p className="muted" style={{ margin: '0 0 12px', lineHeight: 1.55 }}>
                  {item.body}
                </p>
                <Link href={item.href} className="btn btn-ghost btn-compact">
                  {item.cta}
                </Link>
              </div>
            ))}
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={5}>
          <h2 className="vendor-manage-section-title">Quick links</h2>
          <div className="table-card" style={{ padding: 18, marginBottom: 20 }}>
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8 }}>
              {QUICK.map((item) => (
                <Link
                  key={item.href}
                  href={item.href}
                  className="btn btn-ghost btn-compact"
                >
                  {item.label}
                </Link>
              ))}
            </div>
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={6}>
          <h2 className="vendor-manage-section-title">Status meanings</h2>
          <div className="table-card" style={{ padding: 18 }}>
            <ul className="muted" style={{ margin: 0, paddingLeft: 18, lineHeight: 1.75 }}>
              <li>
                <strong>placed</strong> — customer just ordered; admin must act
              </li>
              <li>
                <strong>confirming</strong> — shop packing / preparing
              </li>
              <li>
                <strong>out_for_delivery</strong> — with rider / on the way
              </li>
              <li>
                <strong>delivered</strong> — complete; check delivery proof if uploaded
              </li>
              <li>
                <strong>cancelled</strong> — stopped; stock restored for tracked items
              </li>
            </ul>
          </div>
        </StaggeredEntrance>
      </div>
    </AdminShell>
  );
}
