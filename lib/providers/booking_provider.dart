import 'package:flutter/foundation.dart';

import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/booking_model.dart';

class BookingProvider extends ChangeNotifier {
  final ApiClient _apiClient;

  BookingProvider({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient.instance;

  List<BookingModel> _activeBookings = [];
  List<BookingModel> _pastBookings = [];
  BookingModel? _selectedBooking;
  FareEstimateModel? _currentFare;

  bool _isLoadingBookings = false;
  bool _isLoadingDetail = false;
  bool _isCalculatingFare = false;
  bool _isSubmitting = false;
  bool _isProcessingPayment = false;
  bool _isSendingSos = false;
  bool _isSubmittingReview = false;
  String? _errorMessage;

  List<BookingModel> get activeBookings => _activeBookings;
  List<BookingModel> get pastBookings => _pastBookings;
  BookingModel? get selectedBooking => _selectedBooking;
  FareEstimateModel? get currentFare => _currentFare;

  bool get isLoadingBookings => _isLoadingBookings;
  bool get isLoadingDetail => _isLoadingDetail;
  bool get isCalculatingFare => _isCalculatingFare;
  bool get isSubmitting => _isSubmitting;
  bool get isProcessingPayment => _isProcessingPayment;
  bool get isSendingSos => _isSendingSos;
  bool get isSubmittingReview => _isSubmittingReview;
  String? get errorMessage => _errorMessage;

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  /// POST /api/bookings/calculate-fare
  Future<FareEstimateModel?> calculateFare({
    required String serviceType,
    required String durationType,
  }) async {
    _isCalculatingFare = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiClient.post(
        ApiConstants.calculateFare,
        data: {
          'serviceType': serviceType,
          'durationType': durationType,
        },
      );

      final data = response['data'] as Map<String, dynamic>?;
      if (data != null) {
        _currentFare = FareEstimateModel.fromJson(data);
      }
      _isCalculatingFare = false;
      notifyListeners();
      return _currentFare;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isCalculatingFare = false;
      notifyListeners();
      return null;
    } catch (e) {
      _errorMessage = 'Could not calculate fare: $e';
      _isCalculatingFare = false;
      notifyListeners();
      return null;
    }
  }

  /// POST /api/bookings (requires pre-verified online payment)
  Future<BookingModel?> createBooking({
    required BeneficiaryDetailsModel beneficiaryDetails,
    required String serviceType,
    required String preferredCompanionGender,
    required String durationType,
    required DateTime scheduledDate,
    required String timeSlot,
    required PickupLocationModel pickupLocation,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    DestinationLocationModel? destinationLocation,
    String matchRadiusPreference = 'pickup',
    List<double>? pickupCoords,
    List<double>? destinationCoords,
    String specialInstructions = '',
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiClient.post(
        ApiConstants.bookings,
        data: {
          'beneficiaryDetails': beneficiaryDetails.toJson(),
          'serviceType': serviceType,
          'preferredCompanionGender': preferredCompanionGender,
          'durationType': durationType,
          'scheduledDate': scheduledDate.toUtc().toIso8601String(),
          'timeSlot': timeSlot,
          'pickupLocation': pickupLocation.toJson(),
          'matchRadiusPreference': matchRadiusPreference,
          if (pickupCoords != null && pickupCoords.length == 2)
            'pickupCoords': pickupCoords,
          if (destinationCoords != null && destinationCoords.length == 2)
            'destinationCoords': destinationCoords,
          'paymentMethod': 'online',
          'paymentStatus': 'paid',
          'razorpayOrderId': razorpayOrderId,
          'razorpayPaymentId': razorpayPaymentId,
          if (destinationLocation != null &&
              (destinationLocation.name.isNotEmpty ||
                  destinationLocation.address.isNotEmpty))
            'destinationLocation': destinationLocation.toJson(),
          if (specialInstructions.trim().isNotEmpty)
            'specialInstructions': specialInstructions.trim(),
        },
      );

      final data = response['data'] as Map<String, dynamic>?;
      final bookingJson = data?['booking'] as Map<String, dynamic>?;
      if (bookingJson == null) {
        throw const ApiException('Invalid booking response from server.');
      }

      final created = BookingModel.fromJson(bookingJson);
      _activeBookings = [created, ..._activeBookings];
      _isSubmitting = false;
      notifyListeners();
      return created;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isSubmitting = false;
      notifyListeners();
      return null;
    } catch (e) {
      _errorMessage = 'Could not create booking: $e';
      _isSubmitting = false;
      notifyListeners();
      return null;
    }
  }

  /// GET /api/bookings/my-bookings?type=active & ?type=past
  Future<void> fetchMyBookings() async {
    _isLoadingBookings = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _apiClient.get(
          ApiConstants.myBookings,
          queryParameters: {'type': 'active', 'limit': 30},
        ),
        _apiClient.get(
          ApiConstants.myBookings,
          queryParameters: {'type': 'past', 'limit': 30},
        ),
      ]);

      _activeBookings = _parseBookingsList(results[0]);
      _pastBookings = _parseBookingsList(results[1]);
      _isLoadingBookings = false;
      notifyListeners();
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoadingBookings = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Unable to load bookings: $e';
      _isLoadingBookings = false;
      notifyListeners();
    }
  }

  /// PATCH /api/bookings/:id/cancel
  Future<bool> cancelBooking({
    required String bookingId,
    String reason = 'Cancelled by customer.',
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiClient.patch(
        '${ApiConstants.bookings}/$bookingId/cancel',
        data: {'reason': reason},
      );
      final data = response['data'] as Map<String, dynamic>?;
      final updatedJson = data?['booking'] as Map<String, dynamic>?;

      _activeBookings =
          _activeBookings.where((item) => item.id != bookingId).toList();
      if (updatedJson != null) {
        _pastBookings = [BookingModel.fromJson(updatedJson), ..._pastBookings];
      }

      _isSubmitting = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isSubmitting = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Could not cancel booking: $e';
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  /// POST /api/payments/create-order (pre-booking checkout or existing booking)
  Future<PaymentOrderModel?> createPaymentOrder({
    required String serviceType,
    required String durationType,
    String? bookingId,
  }) async {
    _isProcessingPayment = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiClient.post(
        ApiConstants.createPaymentOrder,
        data: {
          'serviceType': serviceType,
          'durationType': durationType,
          if (bookingId != null && bookingId.isNotEmpty) 'bookingId': bookingId,
        },
      );
      final data = response['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw const ApiException('Invalid payment order response.');
      }

      _isProcessingPayment = false;
      notifyListeners();
      return PaymentOrderModel.fromJson(data);
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isProcessingPayment = false;
      notifyListeners();
      return null;
    } catch (e) {
      _errorMessage = 'Failed to create payment order: $e';
      _isProcessingPayment = false;
      notifyListeners();
      return null;
    }
  }

  /// POST /api/payments/verify (verifies online Razorpay payment prior to booking)
  Future<VerifiedPaymentResult?> verifyCheckoutPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    _isProcessingPayment = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiClient.post(
        ApiConstants.verifyPayment,
        data: {
          'razorpayOrderId': razorpayOrderId,
          'razorpayPaymentId': razorpayPaymentId,
          'razorpaySignature': razorpaySignature,
        },
      );

      final data = response['data'] as Map<String, dynamic>?;
      if (data == null || data['verified'] != true) {
        throw const ApiException('Payment verification failed on server.');
      }

      _isProcessingPayment = false;
      notifyListeners();
      return VerifiedPaymentResult(
        razorpayOrderId: razorpayOrderId,
        razorpayPaymentId: razorpayPaymentId,
        razorpaySignature: razorpaySignature,
      );
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isProcessingPayment = false;
      notifyListeners();
      return null;
    } catch (e) {
      _errorMessage = 'Payment verification failed: $e';
      _isProcessingPayment = false;
      notifyListeners();
      return null;
    }
  }

  /// GET /api/bookings/:id/live-status
  Future<BookingModel?> fetchLiveStatus(
    String bookingId, {
    bool silent = false,
  }) async {
    if (!silent) {
      _isLoadingDetail = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final response = await _apiClient.get(
        '${ApiConstants.bookings}/$bookingId/live-status',
      );
      final data = response['data'] as Map<String, dynamic>?;
      final bookingJson = data?['booking'] as Map<String, dynamic>?;
      if (bookingJson == null) {
        throw const ApiException('Invalid live status response.');
      }

      final updated = BookingModel.fromJson(bookingJson);
      _selectedBooking = updated;
      _syncBookingInLists(updated);

      _isLoadingDetail = false;
      notifyListeners();
      return updated;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoadingDetail = false;
      notifyListeners();
      return null;
    } catch (e) {
      _errorMessage = 'Could not load live status: $e';
      _isLoadingDetail = false;
      notifyListeners();
      return null;
    }
  }

  /// Applies real-time Socket.IO `booking_updated` payload to selectedBooking.
  void applySocketUpdate(Map<String, dynamic> payload) {
    final payloadBookingId = (payload['bookingId'] ?? '').toString();
    final current = _selectedBooking;
    if (current == null || current.id != payloadBookingId) return;

    final newStatus = (payload['status'] ?? current.status).toString();
    final rawTimeline = payload['timelineUpdates'];
    final updatedTimeline = rawTimeline is List
        ? rawTimeline
            .whereType<Map<String, dynamic>>()
            .map(TimelineUpdateModel.fromJson)
            .toList()
        : current.timelineUpdates;

    final updated = current.copyWith(
      status: newStatus,
      isStartPinVerified: payload['isStartPinVerified'] is bool
          ? payload['isStartPinVerified'] as bool
          : null,
      isDropPinVerified: payload['isDropPinVerified'] is bool
          ? payload['isDropPinVerified'] as bool
          : null,
      actualStartTime: payload['actualStartTime'] != null
          ? DateTime.tryParse(payload['actualStartTime'].toString())
          : null,
      actualEndTime: payload['actualEndTime'] != null
          ? DateTime.tryParse(payload['actualEndTime'].toString())
          : null,
      bookedDurationMinutes:
          (payload['bookedDurationMinutes'] as num?)?.toInt(),
      actualDurationMinutes:
          (payload['actualDurationMinutes'] as num?)?.toInt(),
      extraMinutesBilled: (payload['extraMinutesBilled'] as num?)?.toInt(),
      overtimeAmount: (payload['overtimeAmount'] as num?)?.toInt(),
      overtimePaymentStatus: payload['overtimePaymentStatus']?.toString(),
      pricing: payload['pricing'] is Map<String, dynamic>
          ? PricingModel.fromJson(payload['pricing'] as Map<String, dynamic>)
          : null,
      timelineUpdates: updatedTimeline,
    );
    _selectedBooking = updated;
    _syncBookingInLists(updated);
    notifyListeners();

    if (newStatus == 'assigned' && current.assignedCompanion == null) {
      fetchLiveStatus(current.id, silent: true);
    }
  }

  /// Applies real-time Socket.IO `partner_location_update` payload to selectedBooking.
  void applyPartnerLocationUpdate(Map<String, dynamic> payload) {
    final payloadBookingId = (payload['bookingId'] ?? '').toString();
    final current = _selectedBooking;
    if (current == null ||
        (payloadBookingId.isNotEmpty && current.id != payloadBookingId)) {
      return;
    }

    final loc = PartnerLocationModel.fromJson(payload);
    if (loc.lat == 0 && loc.lng == 0) return;

    final updated = current.copyWith(lastPartnerLocation: loc);
    _selectedBooking = updated;
    _syncBookingInLists(updated);
    notifyListeners();
  }

  /// POST /api/bookings/:id/pay-overtime
  Future<BookingModel?> payOvertime(
    String bookingId, {
    String? razorpayOrderId,
    String? razorpayPaymentId,
    String? razorpaySignature,
  }) async {
    _isProcessingPayment = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiClient.post(
        '${ApiConstants.bookings}/$bookingId/pay-overtime',
        data: {
          if (razorpayOrderId != null && razorpayOrderId.isNotEmpty)
            'razorpayOrderId': razorpayOrderId,
          if (razorpayPaymentId != null && razorpayPaymentId.isNotEmpty)
            'razorpayPaymentId': razorpayPaymentId,
          if (razorpaySignature != null && razorpaySignature.isNotEmpty)
            'razorpaySignature': razorpaySignature,
        },
      );

      final data = response['data'] as Map<String, dynamic>?;
      final bookingJson = data?['booking'] as Map<String, dynamic>?;
      if (bookingJson == null) {
        throw const ApiException('Invalid overtime payment response.');
      }

      final updated = BookingModel.fromJson(bookingJson);
      _selectedBooking = updated;
      _syncBookingInLists(updated);

      _isProcessingPayment = false;
      notifyListeners();
      return updated;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isProcessingPayment = false;
      notifyListeners();
      return null;
    } catch (e) {
      _errorMessage = 'Could not pay overtime charge: $e';
      _isProcessingPayment = false;
      notifyListeners();
      return null;
    }
  }

  /// POST /api/bookings/:id/sos
  Future<bool> triggerSos({
    required String bookingId,
    required double lat,
    required double lng,
    String? address,
    String? message,
  }) async {
    _isSendingSos = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _apiClient.post(
        '${ApiConstants.bookings}/$bookingId/sos',
        data: {
          'lat': lat,
          'lng': lng,
          if (address != null && address.trim().isNotEmpty)
            'address': address.trim(),
          if (message != null && message.trim().isNotEmpty)
            'message': message.trim(),
        },
      );

      _isSendingSos = false;
      notifyListeners();
      await fetchLiveStatus(bookingId, silent: true);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isSendingSos = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Failed to send SOS alert: $e';
      _isSendingSos = false;
      notifyListeners();
      return false;
    }
  }

  /// POST /api/bookings/:id/review
  Future<bool> submitReview({
    required String bookingId,
    required int rating,
    required String feedback,
  }) async {
    _isSubmittingReview = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _apiClient.post(
        '${ApiConstants.bookings}/$bookingId/review',
        data: {
          'rating': rating,
          'feedback': feedback.trim(),
        },
      );

      if (_selectedBooking?.id == bookingId) {
        _selectedBooking = _selectedBooking!.copyWith(isReviewed: true);
        _syncBookingInLists(_selectedBooking!);
      }

      _isSubmittingReview = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isSubmittingReview = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Could not submit review: $e';
      _isSubmittingReview = false;
      notifyListeners();
      return false;
    }
  }

  void _syncBookingInLists(BookingModel updated) {
    final isPast = updated.status == 'completed' || updated.status == 'cancelled';
    _activeBookings =
        _activeBookings.where((b) => b.id != updated.id).toList();
    _pastBookings = _pastBookings.where((b) => b.id != updated.id).toList();

    if (isPast) {
      _pastBookings = [updated, ..._pastBookings];
    } else {
      _activeBookings = [updated, ..._activeBookings];
    }
  }

  List<BookingModel> _parseBookingsList(Map<String, dynamic> response) {
    final data = response['data'] as Map<String, dynamic>?;
    final list = data?['bookings'];
    if (list is! List) return const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(BookingModel.fromJson)
        .toList();
  }
}
