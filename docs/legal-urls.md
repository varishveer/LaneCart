# Lane Cart — public legal URLs (Customers)

Customers Backend serves these pages (no auth):

| Page | Path | Production URL |
|------|------|----------------|
| Privacy Policy | `/privacy` | `https://api.lanecart.app/privacy` |
| Terms of Service | `/terms` | `https://api.lanecart.app/terms` |
| Stylesheet | `/legal/style.css` | — |

Local: start Customers Backend (`npm run dev` on port **2100**), then open  
`http://127.0.0.1:2100/privacy` and `http://127.0.0.1:2100/terms`.

**Play Console:** paste the production Privacy URL under App content / Store listing.

**App:** Help & Support opens these in the browser; Create Account shows agree links.  
Override host with `--dart-define=LEGAL_BASE_URL=https://your-api.example.com`.
