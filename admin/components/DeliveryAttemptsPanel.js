'use client';

const REASON_LABELS = {
  customer_unavailable: 'Customer not available',
  wrong_address: 'Wrong address',
  customer_refused: 'Customer refused',
  unreachable: 'Could not reach customer',
  other: 'Other',
};

export function deliveryFailureReasonLabel(reason) {
  const key = String(reason || '').trim().toLowerCase();
  if (!key) return '—';
  return REASON_LABELS[key] || key.replaceAll('_', ' ');
}

/**
 * Shows rider "Unable to deliver" attempt history on admin order pages.
 */
export default function DeliveryAttemptsPanel({ order, compact = false }) {
  const attempts = Array.isArray(order?.deliveryAttempts)
    ? order.deliveryAttempts
    : [];
  const lastReason = String(order?.lastDeliveryFailureReason || '').trim();

  if (!attempts.length && !lastReason) return null;

  const sorted = [...attempts].sort((a, b) => {
    const ta = a?.at ? new Date(a.at).getTime() : 0;
    const tb = b?.at ? new Date(b.at).getTime() : 0;
    return tb - ta;
  });

  return (
    <div
      className={
        compact
          ? 'delivery-attempts-panel delivery-attempts-panel-compact'
          : 'delivery-attempts-panel'
      }
    >
      <div className="delivery-attempts-title">
        Unable to deliver
        {sorted.length ? (
          <span className="delivery-attempts-count">{sorted.length}</span>
        ) : null}
      </div>
      {lastReason && !sorted.length ? (
        <p className="delivery-attempts-empty-note">
          Last reason: {deliveryFailureReasonLabel(lastReason)}
        </p>
      ) : null}
      {sorted.length ? (
        <ul className="delivery-attempts-list">
          {sorted.map((row, index) => {
            const key = `${row.riderId || 'rider'}-${row.at || index}-${index}`;
            return (
              <li key={key} className="delivery-attempts-item">
                <div className="delivery-attempts-item-top">
                  <strong>
                    {deliveryFailureReasonLabel(row.reason)}
                  </strong>
                  <span>
                    {row.at
                      ? new Date(row.at).toLocaleString()
                      : '—'}
                  </span>
                </div>
                <div className="delivery-attempts-item-meta">
                  {row.riderName || 'Rider'}
                  {row.hadPicked ? ' · had picked' : ' · before pickup'}
                </div>
                {row.note ? (
                  <div className="delivery-attempts-item-note">{row.note}</div>
                ) : null}
              </li>
            );
          })}
        </ul>
      ) : null}
    </div>
  );
}
