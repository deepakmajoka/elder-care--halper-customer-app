import 'package:flutter/foundation.dart';

class ApiConstants {
  ApiConstants._();

  /// Mac's local Wi-Fi IP for physical Android/iOS device testing.
  /// Override anytime via `--dart-define=API_HOST=your_ip`.
  static const String physicalDeviceHost = String.fromEnvironment(
    'API_HOST',
    defaultValue: '192.168.0.111',
  );

  static const int serverPort = 5001;

  static const String _explicitBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get serverOrigin {
    if (_explicitBaseUrl.isNotEmpty) {
      return _explicitBaseUrl.replaceAll(RegExp(r'/api/?$'), '');
    }
    if (physicalDeviceHost.isNotEmpty) {
      return 'http://$physicalDeviceHost:$serverPort';
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:$serverPort';
    }
    return 'http://localhost:$serverPort';
  }

  static String get baseUrl => '$serverOrigin/api';
  static String get socketUrl => serverOrigin;

  /// Converts relative upload paths (/uploads/...) into full URLs while keeping
  /// Cloudinary https:// URLs unchanged.
  static String resolveAssetUrl(String pathOrUrl) {
    if (pathOrUrl.isEmpty) return '';
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
      return pathOrUrl;
    }
    final normalized = pathOrUrl.startsWith('/') ? pathOrUrl : '/$pathOrUrl';
    return '$serverOrigin$normalized';
  }

  // Auth & Profile
  static const String sendOtp = '/auth/send-otp';
  static const String verifyOtp = '/auth/verify-otp';
  static const String me = '/auth/me';
  static const String updateProfile = '/auth/profile';
  static const String updateFcmToken = '/auth/fcm-token';

  // Bookings & Pricing
  static const String calculateFare = '/bookings/calculate-fare';
  static const String bookings = '/bookings';
  static const String myBookings = '/bookings/my-bookings';

  // Payments
  static const String createPaymentOrder = '/payments/create-order';
  static const String verifyPayment = '/payments/verify';

  // Local Storage Keys
  static const String jwtTokenKey = 'carebuddy_customer_jwt_token';
}
