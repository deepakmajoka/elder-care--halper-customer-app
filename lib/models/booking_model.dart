import 'user_model.dart';

class ServiceOption {
  final String key;
  final String title;
  final String shortTitle;
  final String subtitle;
  final String startingPrice;

  const ServiceOption({
    required this.key,
    required this.title,
    required this.shortTitle,
    required this.subtitle,
    required this.startingPrice,
  });

  static const List<ServiceOption> all = [
    ServiceOption(
      key: 'hospital_visit',
      title: 'Hospital Visit Companion',
      shortTitle: 'Hospital Visit',
      subtitle:
          'Doctor consultation, lab tests, wheelchair help & safe drop home',
      startingPrice: '₹599 / 4 hrs',
    ),
    ServiceOption(
      key: 'shopping_helper',
      title: 'Shopping Helper (Mall / Market)',
      shortTitle: 'Shopping Helper',
      subtitle:
          'Carry grocery & shopping bags, companion support at malls or markets',
      startingPrice: '₹399 / 2 hrs',
    ),
    ServiceOption(
      key: 'bank_govt_work',
      title: 'Bank & Govt Work',
      shortTitle: 'Bank / Govt Work',
      subtitle:
          'Queue assistance, pension/KYC visits, passbook & paperwork support',
      startingPrice: '₹399 / 2 hrs',
    ),
    ServiceOption(
      key: 'medicine_errand',
      title: 'Medicine & Lab Errand',
      shortTitle: 'Medicine Errand',
      subtitle:
          'Pharmacy pickup, prescription verification & diagnostic sample runs',
      startingPrice: '₹349 / 2 hrs',
    ),
  ];

  static ServiceOption byKey(String key) {
    return all.firstWhere(
      (item) => item.key == key,
      orElse: () => all.first,
    );
  }
}

class DurationOption {
  final String key;
  final String label;
  final String subtitle;

  const DurationOption({
    required this.key,
    required this.label,
    required this.subtitle,
  });

  static const List<DurationOption> all = [
    DurationOption(
      key: '2_hours_shopping',
      label: '2 Hours',
      subtitle: 'Quick shopping or errand',
    ),
    DurationOption(
      key: 'half_day_4hrs',
      label: 'Half Day (4 Hrs)',
      subtitle: 'Hospital OPD or market visit',
    ),
    DurationOption(
      key: 'full_day_8hrs',
      label: 'Full Day (8 Hrs)',
      subtitle: 'Tests, procedures & full support',
    ),
  ];

  static DurationOption byKey(String key) {
    return all.firstWhere(
      (item) => item.key == key,
      orElse: () => all.first,
    );
  }
}

class FareEstimateModel {
  final String serviceType;
  final String durationType;
  final String durationLabel;
  final String currency;
  final int baseAmount;
  final int platformFee;
  final int totalAmount;

  const FareEstimateModel({
    required this.serviceType,
    required this.durationType,
    required this.durationLabel,
    required this.currency,
    required this.baseAmount,
    required this.platformFee,
    required this.totalAmount,
  });

  factory FareEstimateModel.fromJson(Map<String, dynamic> json) {
    return FareEstimateModel(
      serviceType: (json['serviceType'] ?? '').toString(),
      durationType: (json['durationType'] ?? '').toString(),
      durationLabel: (json['durationLabel'] ?? '').toString(),
      currency: (json['currency'] ?? 'INR').toString(),
      baseAmount: (json['baseAmount'] as num?)?.toInt() ?? 0,
      platformFee: (json['platformFee'] as num?)?.toInt() ?? 0,
      totalAmount: (json['totalAmount'] as num?)?.toInt() ?? 0,
    );
  }
}

class BeneficiaryDetailsModel {
  final String name;
  final int? age;
  final String gender;
  final String phone;
  final String relation;

  const BeneficiaryDetailsModel({
    required this.name,
    this.age,
    required this.gender,
    required this.phone,
    this.relation = 'Self',
  });

  factory BeneficiaryDetailsModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const BeneficiaryDetailsModel(
        name: '',
        gender: 'female',
        phone: '',
      );
    }
    return BeneficiaryDetailsModel(
      name: (json['name'] ?? '').toString(),
      age: (json['age'] as num?)?.toInt(),
      gender: (json['gender'] ?? 'female').toString(),
      phone: (json['phone'] ?? '').toString(),
      relation: (json['relation'] ?? 'Self').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name.trim(),
      if (age != null) 'age': age,
      'gender': gender,
      'phone': phone.trim(),
      'relation': relation.trim().isEmpty ? 'Self' : relation.trim(),
    };
  }
}

class PickupLocationModel {
  final String address;
  final String landmark;
  final double? lat;
  final double? lng;

  const PickupLocationModel({
    required this.address,
    this.landmark = '',
    this.lat,
    this.lng,
  });

  factory PickupLocationModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PickupLocationModel(address: '');
    return PickupLocationModel(
      address: (json['address'] ?? '').toString(),
      landmark: (json['landmark'] ?? '').toString(),
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'address': address.trim(),
      if (landmark.trim().isNotEmpty) 'landmark': landmark.trim(),
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
    };
  }
}

class DestinationLocationModel {
  final String name;
  final String address;
  final double? lat;
  final double? lng;

  const DestinationLocationModel({
    this.name = '',
    this.address = '',
    this.lat,
    this.lng,
  });

  factory DestinationLocationModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const DestinationLocationModel();
    return DestinationLocationModel(
      name: (json['name'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name.trim(),
      'address': address.trim(),
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
    };
  }
}

class PricingModel {
  final int baseAmount;
  final int platformFee;
  final int totalAmount;
  final String paymentStatus;
  final String razorpayOrderId;
  final String razorpayPaymentId;

  const PricingModel({
    required this.baseAmount,
    required this.platformFee,
    required this.totalAmount,
    required this.paymentStatus,
    this.razorpayOrderId = '',
    this.razorpayPaymentId = '',
  });

  factory PricingModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const PricingModel(
        baseAmount: 0,
        platformFee: 0,
        totalAmount: 0,
        paymentStatus: 'pending',
      );
    }
    return PricingModel(
      baseAmount: (json['baseAmount'] as num?)?.toInt() ?? 0,
      platformFee: (json['platformFee'] as num?)?.toInt() ?? 0,
      totalAmount: (json['totalAmount'] as num?)?.toInt() ?? 0,
      paymentStatus: (json['paymentStatus'] ?? 'pending').toString(),
      razorpayOrderId: (json['razorpayOrderId'] ?? '').toString(),
      razorpayPaymentId: (json['razorpayPaymentId'] ?? '').toString(),
    );
  }
}

class TimelineUpdateModel {
  final String id;
  final String status;
  final String message;
  final String photoUrl;
  final DateTime? timestamp;

  const TimelineUpdateModel({
    required this.id,
    required this.status,
    required this.message,
    this.photoUrl = '',
    this.timestamp,
  });

  factory TimelineUpdateModel.fromJson(Map<String, dynamic> json) {
    return TimelineUpdateModel(
      id: (json['_id'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      message: (json['message'] ?? '').toString(),
      photoUrl: (json['photoUrl'] ?? '').toString(),
      timestamp: DateTime.tryParse((json['timestamp'] ?? '').toString()),
    );
  }
}

class VerifiedPaymentResult {
  final String razorpayOrderId;
  final String razorpayPaymentId;
  final String razorpaySignature;

  const VerifiedPaymentResult({
    required this.razorpayOrderId,
    required this.razorpayPaymentId,
    required this.razorpaySignature,
  });
}

class PaymentOrderModel {
  final String mode;
  final String keyId;
  final String orderId;
  final int amountPaise;
  final int amountInInr;
  final String currency;
  final String bookingId;
  final String bookingCode;

  const PaymentOrderModel({
    required this.mode,
    required this.keyId,
    required this.orderId,
    required this.amountPaise,
    required this.amountInInr,
    required this.currency,
    this.bookingId = '',
    this.bookingCode = '',
  });

  factory PaymentOrderModel.fromJson(Map<String, dynamic> json) {
    return PaymentOrderModel(
      mode: (json['mode'] ?? 'mock').toString(),
      keyId: (json['keyId'] ?? '').toString(),
      orderId: (json['orderId'] ?? '').toString(),
      amountPaise: (json['amount'] as num?)?.toInt() ?? 0,
      amountInInr: (json['amountInInr'] as num?)?.toInt() ?? 0,
      currency: (json['currency'] ?? 'INR').toString(),
      bookingId: (json['bookingId'] ?? '').toString(),
      bookingCode: (json['bookingCode'] ?? '').toString(),
    );
  }
}

class PartnerLocationModel {
  final double lat;
  final double lng;
  final String locationText;
  final String city;
  final String state;
  final DateTime? updatedAt;

  const PartnerLocationModel({
    required this.lat,
    required this.lng,
    this.locationText = '',
    this.city = '',
    this.state = '',
    this.updatedAt,
  });

  factory PartnerLocationModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const PartnerLocationModel(lat: 0, lng: 0);
    }

    double? parsedLng;
    double? parsedLat;
    final rawCoords = json['coordinates'];
    if (rawCoords is List && rawCoords.length == 2) {
      parsedLng = (rawCoords[0] as num?)?.toDouble();
      parsedLat = (rawCoords[1] as num?)?.toDouble();
    }
    parsedLat ??= (json['lat'] as num?)?.toDouble() ?? 0;
    parsedLng ??= (json['lng'] as num?)?.toDouble() ?? 0;

    return PartnerLocationModel(
      lat: parsedLat,
      lng: parsedLng,
      locationText: (json['locationText'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      state: (json['state'] ?? '').toString(),
      updatedAt: DateTime.tryParse(
        (json['updatedAt'] ?? json['timestamp'] ?? '').toString(),
      ),
    );
  }
}

class BookingModel {
  final String id;
  final String bookingCode;
  final BeneficiaryDetailsModel beneficiaryDetails;
  final String serviceType;
  final String preferredCompanionGender;
  final String durationType;
  final DateTime? scheduledDate;
  final String timeSlot;
  final PickupLocationModel pickupLocation;
  final DestinationLocationModel destinationLocation;
  final List<double>? pickupCoords;
  final List<double>? destinationCoords;
  final String matchRadiusPreference;
  final PartnerLocationModel? lastPartnerLocation;
  final String startPin;
  final bool isStartPinVerified;
  final String dropPin;
  final bool isDropPinVerified;
  final DateTime? actualStartTime;
  final DateTime? actualEndTime;
  final int bookedDurationMinutes;
  final int? actualDurationMinutes;
  final int extraMinutesBilled;
  final int overtimeAmount;
  final String overtimePaymentStatus;
  final String specialInstructions;
  final PricingModel pricing;
  final UserModel? assignedCompanion;
  final String status;
  final List<TimelineUpdateModel> timelineUpdates;
  final bool isReviewed;
  final String cancellationReason;
  final DateTime? createdAt;

  const BookingModel({
    required this.id,
    required this.bookingCode,
    required this.beneficiaryDetails,
    required this.serviceType,
    required this.preferredCompanionGender,
    required this.durationType,
    required this.scheduledDate,
    required this.timeSlot,
    required this.pickupLocation,
    required this.destinationLocation,
    this.pickupCoords,
    this.destinationCoords,
    this.matchRadiusPreference = 'pickup',
    this.lastPartnerLocation,
    this.startPin = '',
    this.isStartPinVerified = false,
    this.dropPin = '',
    this.isDropPinVerified = false,
    this.actualStartTime,
    this.actualEndTime,
    this.bookedDurationMinutes = 120,
    this.actualDurationMinutes,
    this.extraMinutesBilled = 0,
    this.overtimeAmount = 0,
    this.overtimePaymentStatus = 'none',
    this.specialInstructions = '',
    required this.pricing,
    this.assignedCompanion,
    required this.status,
    this.timelineUpdates = const [],
    this.isReviewed = false,
    this.cancellationReason = '',
    this.createdAt,
  });

  bool get isCancellable => const [
        'pending_assignment',
        'assigned',
        'companion_on_way',
      ].contains(status);

  bool get isActiveTrip => const [
        'assigned',
        'companion_on_way',
        'reached_pickup',
        'in_progress',
        'reached_hospital_or_market',
        'consultation_or_shopping_done',
        'awaiting_overtime_payment',
      ].contains(status);

  bool get isPaid => pricing.paymentStatus == 'paid';

  BookingModel copyWith({
    String? status,
    List<TimelineUpdateModel>? timelineUpdates,
    bool? isReviewed,
    UserModel? assignedCompanion,
    PartnerLocationModel? lastPartnerLocation,
    bool? isStartPinVerified,
    bool? isDropPinVerified,
    DateTime? actualStartTime,
    DateTime? actualEndTime,
    int? bookedDurationMinutes,
    int? actualDurationMinutes,
    int? extraMinutesBilled,
    int? overtimeAmount,
    String? overtimePaymentStatus,
    PricingModel? pricing,
  }) {
    return BookingModel(
      id: id,
      bookingCode: bookingCode,
      beneficiaryDetails: beneficiaryDetails,
      serviceType: serviceType,
      preferredCompanionGender: preferredCompanionGender,
      durationType: durationType,
      scheduledDate: scheduledDate,
      timeSlot: timeSlot,
      pickupLocation: pickupLocation,
      destinationLocation: destinationLocation,
      pickupCoords: pickupCoords,
      destinationCoords: destinationCoords,
      matchRadiusPreference: matchRadiusPreference,
      lastPartnerLocation: lastPartnerLocation ?? this.lastPartnerLocation,
      startPin: startPin,
      isStartPinVerified: isStartPinVerified ?? this.isStartPinVerified,
      dropPin: dropPin,
      isDropPinVerified: isDropPinVerified ?? this.isDropPinVerified,
      actualStartTime: actualStartTime ?? this.actualStartTime,
      actualEndTime: actualEndTime ?? this.actualEndTime,
      bookedDurationMinutes:
          bookedDurationMinutes ?? this.bookedDurationMinutes,
      actualDurationMinutes:
          actualDurationMinutes ?? this.actualDurationMinutes,
      extraMinutesBilled: extraMinutesBilled ?? this.extraMinutesBilled,
      overtimeAmount: overtimeAmount ?? this.overtimeAmount,
      overtimePaymentStatus:
          overtimePaymentStatus ?? this.overtimePaymentStatus,
      specialInstructions: specialInstructions,
      pricing: pricing ?? this.pricing,
      assignedCompanion: assignedCompanion ?? this.assignedCompanion,
      status: status ?? this.status,
      timelineUpdates: timelineUpdates ?? this.timelineUpdates,
      isReviewed: isReviewed ?? this.isReviewed,
      cancellationReason: cancellationReason,
      createdAt: createdAt,
    );
  }

  String get readableStatus {
    switch (status) {
      case 'pending_assignment':
        return 'Finding Companion';
      case 'assigned':
        return 'Companion Assigned';
      case 'companion_on_way':
        return 'On the Way';
      case 'reached_pickup':
        return 'Reached Pickup';
      case 'in_progress':
        return 'In Progress';
      case 'reached_hospital_or_market':
        return 'At Destination';
      case 'consultation_or_shopping_done':
        return 'Heading Back Home';
      case 'awaiting_overtime_payment':
        return 'Overtime Payment Due';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status;
    }
  }

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    final rawCompanion = json['assignedCompanion'];
    final rawTimeline = json['timelineUpdates'];
    final rawLastLoc = json['lastPartnerLocation'];

    List<double>? parsePair(dynamic raw) {
      if (raw is List && raw.length == 2) {
        final a = (raw[0] as num?)?.toDouble();
        final b = (raw[1] as num?)?.toDouble();
        if (a != null && b != null) return [a, b];
      }
      return null;
    }

    return BookingModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      bookingCode: (json['bookingCode'] ?? '').toString(),
      beneficiaryDetails: BeneficiaryDetailsModel.fromJson(
        json['beneficiaryDetails'] as Map<String, dynamic>?,
      ),
      serviceType: (json['serviceType'] ?? 'hospital_visit').toString(),
      preferredCompanionGender:
          (json['preferredCompanionGender'] ?? 'any').toString(),
      durationType: (json['durationType'] ?? 'half_day_4hrs').toString(),
      scheduledDate:
          DateTime.tryParse((json['scheduledDate'] ?? '').toString()),
      timeSlot: (json['timeSlot'] ?? '').toString(),
      pickupLocation: PickupLocationModel.fromJson(
        json['pickupLocation'] as Map<String, dynamic>?,
      ),
      destinationLocation: DestinationLocationModel.fromJson(
        json['destinationLocation'] as Map<String, dynamic>?,
      ),
      pickupCoords: parsePair(json['pickupCoords']),
      destinationCoords: parsePair(json['destinationCoords']),
      matchRadiusPreference:
          (json['matchRadiusPreference'] ?? 'pickup').toString(),
      lastPartnerLocation: rawLastLoc is Map<String, dynamic>
          ? PartnerLocationModel.fromJson(rawLastLoc)
          : null,
      startPin: (json['startPin'] ?? '').toString(),
      isStartPinVerified: json['isStartPinVerified'] == true,
      dropPin: (json['dropPin'] ?? '').toString(),
      isDropPinVerified: json['isDropPinVerified'] == true,
      actualStartTime:
          DateTime.tryParse((json['actualStartTime'] ?? '').toString()),
      actualEndTime:
          DateTime.tryParse((json['actualEndTime'] ?? '').toString()),
      bookedDurationMinutes:
          (json['bookedDurationMinutes'] as num?)?.toInt() ??
              _defaultDurationMinutes(
                (json['durationType'] ?? 'half_day_4hrs').toString(),
              ),
      actualDurationMinutes:
          (json['actualDurationMinutes'] as num?)?.toInt(),
      extraMinutesBilled:
          (json['extraMinutesBilled'] as num?)?.toInt() ?? 0,
      overtimeAmount: (json['overtimeAmount'] as num?)?.toInt() ?? 0,
      overtimePaymentStatus:
          (json['overtimePaymentStatus'] ?? 'none').toString(),
      specialInstructions: (json['specialInstructions'] ?? '').toString(),
      pricing: PricingModel.fromJson(json['pricing'] as Map<String, dynamic>?),
      assignedCompanion: rawCompanion is Map<String, dynamic>
          ? UserModel.fromJson(rawCompanion)
          : null,
      status: (json['status'] ?? 'pending_assignment').toString(),
      timelineUpdates: rawTimeline is List
          ? rawTimeline
              .whereType<Map<String, dynamic>>()
              .map(TimelineUpdateModel.fromJson)
              .toList()
          : const [],
      isReviewed: json['isReviewed'] == true,
      cancellationReason: (json['cancellationReason'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
    );
  }

  static int _defaultDurationMinutes(String durationType) {
    switch (durationType) {
      case '2_hours_shopping':
        return 120;
      case 'full_day_8hrs':
        return 480;
      case 'half_day_4hrs':
      default:
        return 240;
    }
  }
}
