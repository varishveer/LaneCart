export default function LoadingScreen({ message = 'Loading admin panel...' }) {
  return (
    <div className="lc-loading">
      <div className="lc-loading-card">
        <img src="/lane_cart_logo.png" alt="Lane Cart" className="lc-loading-logo" />
        <div className="lc-loading-title">Lane Cart Admin</div>
        <p className="lc-loading-msg">{message}</p>
        <div className="lc-loading-spinner" />
      </div>
    </div>
  );
}
