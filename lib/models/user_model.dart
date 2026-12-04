class AddressModel {
  final String street;
  final String city;
  final String pincode;
  final List<double>? coordinates;

  const AddressModel({
    this.street = '',
    this.city = '',
    this.pincode = '',
    this.coordinates,
  });

  factory AddressModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const AddressModel();
    final rawCoords = json['coordinates'];
    List<double>? coords;
    if (rawCoords is List && rawCoords.length == 2) {
      final lat = (rawCoords[0] as num?)?.toDouble();
      final lng = (rawCoords[1] as num?)?.toDouble();
      if (lat != null && lng != null) {
        coords = [lat, lng];
      }
    }
    return AddressModel(
      street: (json['street'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      pincode: (json['pincode'] ?? '').toString(),
      coordinates: coords,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'street': street,
      'city': city,
      'pincode': pincode,
      if (coordinates != null && coordinates!.length == 2)
        'coordinates': coordinates,
    };
  }

  String get formatted {
    final parts = [street, city, pincode]
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return parts.join(', ');
  }
}

class CompanionSummaryModel {
  final String qualification;
  final String kycStatus;
  final double rating;
  final int totalTrips;

  const CompanionSummaryModel({
    this.qualification = '',
    this.kycStatus = '',
    this.rating = 5.0,
    this.totalTrips = 0,
  });

  bool get isKycApproved => kycStatus == 'approved' || kycStatus == 'verified';

  factory CompanionSummaryModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const CompanionSummaryModel();
    return CompanionSummaryModel(
      qualification: (json['qualification'] ?? '').toString(),
      kycStatus: (json['kycStatus'] ?? '').toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      totalTrips: (json['totalTrips'] as num?)?.toInt() ?? 0,
    );
  }
}

class UserModel {
  final String id;
  final String fullName;
  final String phone;
  final String? email;
  final String? gender;
  final int? age;
  final String profilePhoto;
  final String role;
  final AddressModel address;
  final bool isAadhaarVerified;
  final String aadhaarLast4;
  final CompanionSummaryModel? companionProfile;

  const UserModel({
    required this.id,
    required this.fullName,
    required this.phone,
    this.email,
    this.gender,
    this.age,
    this.profilePhoto = '',
    required this.role,
    this.address = const AddressModel(),
    this.isAadhaarVerified = false,
    this.aadhaarLast4 = '',
    this.companionProfile,
  });

  bool get isProfileComplete => fullName.trim().isNotEmpty;
  bool get isGovtVerified =>
      isAadhaarVerified || (companionProfile?.isKycApproved ?? false);

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      fullName: (json['fullName'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      email: json['email']?.toString(),
      gender: json['gender']?.toString(),
      age: (json['age'] as num?)?.toInt(),
      profilePhoto: (json['profilePhoto'] ?? '').toString(),
      role: (json['role'] ?? 'customer').toString(),
      address: AddressModel.fromJson(json['address'] as Map<String, dynamic>?),
      isAadhaarVerified: json['isAadhaarVerified'] == true,
      aadhaarLast4: (json['aadhaarLast4'] ?? '').toString(),
      companionProfile: json['companionProfile'] is Map<String, dynamic>
          ? CompanionSummaryModel.fromJson(
              json['companionProfile'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}
