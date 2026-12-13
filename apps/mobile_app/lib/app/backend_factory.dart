import 'package:home_service_core/home_service_core.dart';

/// Selects between the in-memory store (standalone) and the local HTTP API
/// (`--dart-define=API_URL=http://localhost:8085`) for live cross-app sync.
final class BackendFactory {
  static const String configuredApiUrl = String.fromEnvironment('API_URL');

  static bool get isUsingHttpApi => configuredApiUrl.trim().isNotEmpty;

  static String get modeLabel => isUsingHttpApi
      ? 'Connected to Dev API ($configuredApiUrl)'
      : 'Standalone Local Store (Demo Mode)';

  static HomeServiceBackend create() {
    if (isUsingHttpApi) {
      return HttpApiBackend(
        baseUrl: Uri.parse(configuredApiUrl.trim()),
      );
    }
    return LocalStoreBackend(seedInitialData: true);
  }
}
