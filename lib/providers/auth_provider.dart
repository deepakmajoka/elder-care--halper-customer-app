import 'package:flutter/foundation.dart';

import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/user_model.dart';

class AuthProvider extends ChangeNotifier {
  final ApiClient _apiClient;

  AuthProvider({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient.instance;

  static const String fixedCustomerRole = 'customer';

  UserModel? _user;
  bool _isLoading = false;
  bool _isOtpSent = false;
  bool _isNewUser = false;
  String? _errorMessage;
  String? _devOtpHint;
  String _pendingPhone = '';

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  bool get isOtpSent => _isOtpSent;
  bool get isNewUser => _isNewUser;
  String? get errorMessage => _errorMessage;
  String? get devOtpHint => _devOtpHint;
  String get pendingPhone => _pendingPhone;

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void resetOtpStep() {
    _isOtpSent = false;
    _devOtpHint = null;
    _errorMessage = null;
    notifyListeners();
  }

  /// Checks saved JWT token on app launch via GET /api/auth/me.
  Future<UserModel?> checkSession() async {
    _errorMessage = null;
    final token = await TokenStorage.getToken();
    if (token == null) {
      _user = null;
      return null;
    }

    try {
      final response = await _apiClient.get(ApiConstants.me);
      final data = response['data'] as Map<String, dynamic>?;
      final userJson = data?['user'] as Map<String, dynamic>?;
      if (userJson == null) {
        await TokenStorage.clearToken();
        _user = null;
        return null;
      }

      final parsed = UserModel.fromJson(userJson);
      if (parsed.role != fixedCustomerRole) {
        await TokenStorage.clearToken();
        _user = null;
        return null;
      }

      _user = parsed;
      notifyListeners();
      return _user;
    } catch (_) {
      await TokenStorage.clearToken();
      _user = null;
      notifyListeners();
      return null;
    }
  }

  /// POST /api/auth/send-otp (always requests customer role)
  Future<bool> sendOtp({required String phone}) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      final response = await _apiClient.post(
        ApiConstants.sendOtp,
        data: {
          'phone': phone,
          'role': fixedCustomerRole,
        },
      );
      final data = response['data'] as Map<String, dynamic>? ?? {};

      _pendingPhone = (data['phone'] ?? phone).toString();
      _devOtpHint = data['otpHint']?.toString();
      _isOtpSent = true;
      _setLoading(false);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _setLoading(false);
      return false;
    } catch (e) {
      _errorMessage = 'Unable to send OTP: $e';
      _setLoading(false);
      return false;
    }
  }

  /// POST /api/auth/verify-otp (automatically sets role: 'customer')
  Future<bool> verifyOtp({
    required String phone,
    required String otp,
  }) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      final response = await _apiClient.post(
        ApiConstants.verifyOtp,
        data: {
          'phone': phone,
          'otp': otp.trim(),
          'role': fixedCustomerRole,
        },
      );

      final data = response['data'] as Map<String, dynamic>? ?? {};
      final token = (data['token'] ?? '').toString();
      final userJson = data['user'] as Map<String, dynamic>?;

      if (token.isEmpty || userJson == null) {
        throw const ApiException('Invalid login response from server.');
      }

      final parsed = UserModel.fromJson(userJson);
      if (parsed.role != fixedCustomerRole) {
        throw ApiException(
          'This phone number is registered as a ${parsed.role}. Please sign in with a CareBuddy customer number.',
        );
      }

      await TokenStorage.saveToken(token);
      _user = parsed;
      _isNewUser = data['isNewUser'] == true;
      _isOtpSent = false;
      _devOtpHint = null;
      _setLoading(false);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _setLoading(false);
      return false;
    } catch (e) {
      _errorMessage = 'OTP verification failed: $e';
      _setLoading(false);
      return false;
    }
  }

  /// PUT /api/auth/profile (automatically includes role: 'customer')
  Future<bool> updateProfile({
    required String fullName,
    String? email,
    String? gender,
    int? age,
    AddressModel? address,
  }) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      final payload = <String, dynamic>{
        'role': fixedCustomerRole,
        'fullName': fullName.trim(),
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        if (gender != null && gender.isNotEmpty) 'gender': gender,
        if (age != null) 'age': age,
        if (address != null) 'address': address.toJson(),
      };

      final response = await _apiClient.put(
        ApiConstants.updateProfile,
        data: payload,
      );
      final data = response['data'] as Map<String, dynamic>?;
      final userJson = data?['user'] as Map<String, dynamic>?;
      if (userJson != null) {
        _user = UserModel.fromJson(userJson);
      }
      _isNewUser = false;
      _setLoading(false);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _setLoading(false);
      return false;
    } catch (e) {
      _errorMessage = 'Could not update profile: $e';
      _setLoading(false);
      return false;
    }
  }

  Future<void> logout() async {
    await TokenStorage.clearToken();
    _user = null;
    _isOtpSent = false;
    _isNewUser = false;
    _devOtpHint = null;
    _errorMessage = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
