/// Đọc từ `--dart-define=GOOGLE_MAPS_API_KEY=...` lúc build/run,
/// không hardcode key trong source (key cũ đã bị lộ, xem ghi chú trong repo).
const String kGoogleMapsApiKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY');
