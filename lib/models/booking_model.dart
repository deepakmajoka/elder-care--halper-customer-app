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
    required this.bookingId,
    required this.bookingCode,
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
      ].contains(status);

  bool get isPaid => pricing.paymentStatus == 'paid';

  BookingModel copyWith({
    String? status,
    List<TimelineUpdateModel>? timelineUpdates,
    bool? isReviewed,
    UserModel? assignedCompanion,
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
      specialInstructions: specialInstructions,
      pricing: pricing,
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
}
