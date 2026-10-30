# Lane Cart Customers

Customer app for **Lane Cart** — browse Aminabad shops, discover local products, and submit product enquiries.

## Run

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=http://<your-pc-ip>:9100
```

Release builds use VPS IP `http://72.61.253.19:9100` by default (same as vendor/delivery apps).
Debug mode probes local LAN hosts on port `9100`.
