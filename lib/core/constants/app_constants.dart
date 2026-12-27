class AppConstants {
  static const String appName = 'SMIB Estimates';

  // Default API Base URL (change to local IP or deployed server)
  // For Android emulator: 10.0.2.2:8080
  // For iOS simulator: localhost:8080
  // For physical device: your machine's LAN IP, e.g. 192.168.1.X:8080
  static const String defaultBaseUrl = 'http://192.168.100.2:8080/api/v1';
  static const String webOrIosBaseUrl = 'http://localhost:8080/api/v1';

  // Storage Keys
  static const String tokenKey = 'smib_auth_token';
  static const String userKey = 'smib_auth_user';
  static const String customBaseUrlKey = 'smib_custom_base_url';

  // Estimate Statuses
  static const String statusDraft = 'Draft';
  static const String statusSent = 'Sent';
  static const String statusAccepted = 'Accepted';
  static const String statusRejected = 'Rejected';

  static const List<String> estimateStatuses = [
    statusDraft,
    statusSent,
    statusAccepted,
    statusRejected,
  ];

  // Common Tax Rates
  static const List<double> commonTaxRates = [0.0, 5.0, 12.0, 18.0, 28.0];
}
