import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/location_service.dart';
import '../../core/theme/app_theme.dart';
import '../../models/booking_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/mock_payment_sheet.dart';
import '../../widgets/primary_button.dart';

class CreateBookingScreen extends StatefulWidget {
  final String initialServiceType;

  const CreateBookingScreen({
    super.key,
    this.initialServiceType = 'hospital_visit',
  });

  @override
  State<CreateBookingScreen> createState() => _CreateBookingScreenState();
}

class _CreateBookingScreenState extends State<CreateBookingScreen> {
  final _formKey = GlobalKey<FormState>();

  late String _serviceType;
  String _durationType = 'half_day_4hrs';
  String _preferredCompanionGender = 'any';
  String _matchRadiusPreference = 'pickup';
  bool _bookingForSelf = false;
  bool _detectingPickupGps = false;

  double? _pickupLat;
  double? _pickupLng;
  double? _destLat;
  double? _destLng;

  final _beneficiaryNameCtrl = TextEditingController();
  final _beneficiaryAgeCtrl = TextEditingController();
  final _beneficiaryPhoneCtrl = TextEditingController();
  final _relationCtrl = TextEditingController(text: 'Mother');
  String _beneficiaryGender = 'female';

  final _pickupAddressCtrl = TextEditingController();
  final _landmarkCtrl = TextEditingController();
  final _destNameCtrl = TextEditingController();
  final _destAddressCtrl = TextEditingController();
  final _instructionsCtrl = TextEditingController();

  DateTime _scheduledDate = DateTime.now().add(const Duration(days: 1));
  String _timeSlot = '09:00 AM - 01:00 PM';

  static const List<String> _timeSlots = [
    '09:00 AM - 11:00 AM',
    '09:00 AM - 01:00 PM',
    '11:00 AM - 03:00 PM',
    '04:00 PM - 06:00 PM',
  ];

  static const List<String> _instructionChips = [
    'Need wheelchair assistance',
    'Help carrying grocery bags',
    'Doctor prescription & lab test help',
    'Safe drop back home required',
  ];

  @override
  void initState() {
    super.initState();
    _serviceType = widget.initialServiceType;
    if (_serviceType == 'shopping_helper') {
      _durationType = '2_hours_shopping';
      _preferredCompanionGender = 'female';
    }

    final user = context.read<AuthProvider>().user;
    if (user != null) {
      if (user.address.formatted.isNotEmpty) {
        _pickupAddressCtrl.text = user.address.formatted;
      }
      if (user.address.coordinates != null &&
          user.address.coordinates!.length == 2) {
        _pickupLat = user.address.coordinates![0];
        _pickupLng = user.address.coordinates![1];
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshFare();
      if (_pickupLat == null || _pickupLng == null) {
        _detectPickupGps(silent: true);
      }
    });
  }

  Future<void> _detectPickupGps({bool silent = false}) async {
    if (!mounted) return;
    setState(() => _detectingPickupGps = true);

    final gps = await CustomerLocationService.detectCurrentLocation();
    if (!mounted) return;

    setState(() {
      _detectingPickupGps = false;
      if (gps != null) {
        _pickupLat = gps.lat;
        _pickupLng = gps.lng;
        if (_pickupAddressCtrl.text.trim().isEmpty &&
            gps.formattedAddress.isNotEmpty) {
          _pickupAddressCtrl.text = gps.formattedAddress;
        }
      }
    });

    if (!silent) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            gps != null
                ? 'GPS captured: ${gps.lat.toStringAsFixed(4)}, ${gps.lng.toStringAsFixed(4)}'
                : 'Unable to fetch GPS. Address will still be saved.',
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _beneficiaryNameCtrl.dispose();
    _beneficiaryAgeCtrl.dispose();
    _beneficiaryPhoneCtrl.dispose();
    _relationCtrl.dispose();
    _pickupAddressCtrl.dispose();
    _landmarkCtrl.dispose();
    _destNameCtrl.dispose();
    _destAddressCtrl.dispose();
    _instructionsCtrl.dispose();
    super.dispose();
  }

  void _refreshFare() {
    context.read<BookingProvider>().calculateFare(
          serviceType: _serviceType,
          durationType: _durationType,
        );
  }

  void _toggleForSelf(bool isSelf) {
    final user = context.read<AuthProvider>().user;
    setState(() {
      _bookingForSelf = isSelf;
      if (isSelf && user != null) {
        _beneficiaryNameCtrl.text = user.fullName;
        _beneficiaryAgeCtrl.text = user.age?.toString() ?? '';
        _beneficiaryPhoneCtrl.text = user.phone;
        _beneficiaryGender = user.gender ?? 'female';
        _relationCtrl.text = 'Self';
        if (_pickupAddressCtrl.text.isEmpty &&
            user.address.formatted.isNotEmpty) {
          _pickupAddressCtrl.text = user.address.formatted;
        }
      } else if (!isSelf) {
        _beneficiaryNameCtrl.clear();
        _beneficiaryAgeCtrl.clear();
        _beneficiaryPhoneCtrl.clear();
        _relationCtrl.text = 'Mother';
      }
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _scheduledDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
    );
    if (picked != null) {
      setState(() => _scheduledDate = picked);
    }
  }

  void _appendInstruction(String chip) {
    final current = _instructionsCtrl.text.trim();
    if (current.contains(chip)) return;
    _instructionsCtrl.text = current.isEmpty ? chip : '$current. $chip';
  }

  Future<void> _submitBooking() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    // Best-effort geocoding if user entered addresses without GPS coordinates yet
    if ((_pickupLat == null || _pickupLng == null) &&
        _pickupAddressCtrl.text.trim().isNotEmpty) {
      final geocodedPickup = await CustomerLocationService.geocodeAddress(
        _pickupAddressCtrl.text.trim(),
      );
      if (geocodedPickup != null) {
        _pickupLat = geocodedPickup.lat;
        _pickupLng = geocodedPickup.lng;
      }
    }
    if ((_destLat == null || _destLng == null) &&
        (_destNameCtrl.text.trim().isNotEmpty ||
            _destAddressCtrl.text.trim().isNotEmpty)) {
      final query = '${_destNameCtrl.text.trim()} ${_destAddressCtrl.text.trim()}'.trim();
      final geocodedDest = await CustomerLocationService.geocodeAddress(query);
      if (geocodedDest != null) {
        _destLat = geocodedDest.lat;
        _destLng = geocodedDest.lng;
      }
    }
    if (!mounted) return;

    final verifiedPayment = await showMockPaymentSheet(
      context,
      serviceType: _serviceType,
      durationType: _durationType,
    );
    if (!mounted) return;

    if (verifiedPayment == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Online payment is mandatory before confirming your booking.',
          ),
          backgroundColor: AppTheme.coralDanger,
        ),
      );
      return;
    }

    final provider = context.read<BookingProvider>();
    final parsedAge = _beneficiaryAgeCtrl.text.trim().isNotEmpty
        ? int.tryParse(_beneficiaryAgeCtrl.text.trim())
        : null;

    final booking = await provider.createBooking(
      beneficiaryDetails: BeneficiaryDetailsModel(
        name: _beneficiaryNameCtrl.text,
        age: parsedAge,
        gender: _beneficiaryGender,
        phone: _beneficiaryPhoneCtrl.text,
        relation: _bookingForSelf ? 'Self' : _relationCtrl.text,
      ),
      serviceType: _serviceType,
      preferredCompanionGender: _preferredCompanionGender,
      durationType: _durationType,
      scheduledDate: _scheduledDate,
      timeSlot: _timeSlot,
      pickupLocation: PickupLocationModel(
        address: _pickupAddressCtrl.text,
        landmark: _landmarkCtrl.text,
        lat: _pickupLat,
        lng: _pickupLng,
      ),
      destinationLocation: DestinationLocationModel(
        name: _destNameCtrl.text,
        address: _destAddressCtrl.text,
        lat: _destLat,
        lng: _destLng,
      ),
      matchRadiusPreference: _matchRadiusPreference,
      pickupCoords: _pickupLat != null && _pickupLng != null
          ? [_pickupLng!, _pickupLat!]
          : null,
      destinationCoords: _destLat != null && _destLng != null
          ? [_destLng!, _destLat!]
          : null,
      specialInstructions: _instructionsCtrl.text,
      razorpayOrderId: verifiedPayment.razorpayOrderId,
      razorpayPaymentId: verifiedPayment.razorpayPaymentId,
    );

    if (booking == null || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Booking ${booking.bookingCode} paid & confirmed!',
        ),
        backgroundColor: AppTheme.successGreen,
      ),
    );
    Navigator.of(context).pop(true);
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final bookingProvider = context.watch<BookingProvider>();
    final fare = bookingProvider.currentFare;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book a Companion'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              if (bookingProvider.errorMessage != null) ...[
                ErrorBanner(
                  message: bookingProvider.errorMessage!,
                  onDismiss: bookingProvider.clearError,
                ),
                const SizedBox(height: 16),
              ],
              const _SectionHeader(
                step: '1',
                title: 'Select Service & Duration',
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ServiceOption.all.map((svc) {
                  final selected = _serviceType == svc.key;
                  return ChoiceChip(
                    label: Text(svc.shortTitle),
                    selected: selected,
                    selectedColor: AppTheme.tealSoft,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w600,
                      color:
                          selected ? AppTheme.navyPrimary : AppTheme.textDark,
                    ),
                    onSelected: (_) {
                      setState(() => _serviceType = svc.key);
                      _refreshFare();
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: DurationOption.all.map((dur) {
                  final selected = _durationType == dur.key;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: InkWell(
                        onTap: () {
                          setState(() => _durationType = dur.key);
                          _refreshFare();
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppTheme.tealSoft
                                : AppTheme.surfaceWhite,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? AppTheme.tealAccent
                                  : AppTheme.borderSubtle,
                              width: selected ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                dur.label,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: AppTheme.navyPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                dur.subtitle,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              _FarePreviewCard(
                fare: fare,
                isLoading: bookingProvider.isCalculatingFare,
              ),
              const SizedBox(height: 22),
              const _SectionHeader(
                step: '2',
                title: 'Who Needs Assistance?',
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Parent / Relative')),
                      selected: !_bookingForSelf,
                      selectedColor: AppTheme.tealSoft,
                      onSelected: (_) => _toggleForSelf(false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('For Myself (Self)')),
                      selected: _bookingForSelf,
                      selectedColor: AppTheme.tealSoft,
                      onSelected: (_) => _toggleForSelf(true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _beneficiaryNameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Person Name *',
                  hintText: 'e.g. Meena Devi',
                ),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Please enter beneficiary name.'
                    : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _beneficiaryAgeCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Age',
                        hintText: 'e.g. 72',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _beneficiaryGender,
                      decoration: const InputDecoration(labelText: 'Gender'),
                      items: const [
                        DropdownMenuItem(value: 'female', child: Text('Female')),
                        DropdownMenuItem(value: 'male', child: Text('Male')),
                        DropdownMenuItem(value: 'other', child: Text('Other')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _beneficiaryGender = val);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _beneficiaryPhoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Contact Phone *',
                        hintText: '+919876543210',
                      ),
                      validator: (v) => (v ?? '').trim().length < 10
                          ? 'Enter valid phone'
                          : null,
                    ),
                  ),
                  if (!_bookingForSelf) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _relationCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Relation',
                          hintText: 'Mother',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 22),
              const _SectionHeader(
                step: '3',
                title: 'Preferred Companion Gender',
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose Female Only for female shoppers or elderly women comfort.',
                style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _GenderPrefTile(
                    label: 'Any',
                    selected: _preferredCompanionGender == 'any',
                    onTap: () =>
                        setState(() => _preferredCompanionGender = 'any'),
                  ),
                  const SizedBox(width: 8),
                  _GenderPrefTile(
                    label: 'Female Only',
                    badge: 'Comfort',
                    selected: _preferredCompanionGender == 'female',
                    onTap: () =>
                        setState(() => _preferredCompanionGender = 'female'),
                  ),
                  const SizedBox(width: 8),
                  _GenderPrefTile(
                    label: 'Male Only',
                    selected: _preferredCompanionGender == 'male',
                    onTap: () =>
                        setState(() => _preferredCompanionGender = 'male'),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const _SectionHeader(
                step: '4',
                title: 'Locations, Date & Instructions',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _pickupAddressCtrl,
                decoration: InputDecoration(
                  labelText: 'Pickup Address *',
                  hintText: 'House / Street / Market Gate',
                  prefixIcon: const Icon(Icons.my_location_rounded),
                  suffixIcon: TextButton(
                    onPressed:
                        _detectingPickupGps ? null : () => _detectPickupGps(),
                    child: Text(
                      _detectingPickupGps ? 'GPS...' : 'Use GPS',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Pickup address is required.'
                    : null,
              ),
              if (_pickupLat != null && _pickupLng != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Pickup GPS ready (${_pickupLat!.toStringAsFixed(4)}, ${_pickupLng!.toStringAsFixed(4)})',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.tealAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _landmarkCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nearby Landmark (Optional)',
                  hintText: 'e.g. Near Metro Gate 2',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _destNameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Hospital / Mall / Market Name',
                  hintText: 'e.g. Max Hospital Saket / Select Citywalk',
                  prefixIcon: Icon(Icons.local_hospital_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _destAddressCtrl,
                decoration: const InputDecoration(
                  labelText: 'Destination Address (Optional)',
                  hintText: 'Area or sector',
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Find Helper Within 8 km of:',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                  color: AppTheme.navyPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _GenderPrefTile(
                    label: 'Pickup Location',
                    badge: 'Default',
                    selected: _matchRadiusPreference == 'pickup',
                    onTap: () =>
                        setState(() => _matchRadiusPreference = 'pickup'),
                  ),
                  const SizedBox(width: 10),
                  _GenderPrefTile(
                    label: 'Hospital / Market Destination',
                    selected: _matchRadiusPreference == 'destination',
                    onTap: () =>
                        setState(() => _matchRadiusPreference = 'destination'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDate,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.calendar_today_outlined, size: 18),
                      label: Text(_formatDate(_scheduledDate)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _timeSlot,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Time Slot'),
                      items: _timeSlots
                          .map(
                            (slot) => DropdownMenuItem(
                              value: slot,
                              child: Text(
                                slot,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _timeSlot = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _instructionsCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Special Instructions (Optional)',
                  hintText: 'e.g. Need wheelchair assistance or carry bags',
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _instructionChips.map((chip) {
                  return ActionChip(
                    label: Text(chip, style: const TextStyle(fontSize: 12)),
                    onPressed: () => _appendInstruction(chip),
                  );
                }).toList(),
              ),
              const SizedBox(height: 22),
              const _SectionHeader(
                step: '5',
                title: 'Payment Method',
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.tealSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.tealAccent, width: 1.8),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.radio_button_checked_rounded,
                      color: AppTheme.tealAccent,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pay Online Now (UPI / Card / NetBanking)',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                              color: AppTheme.navyPrimary,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            '100% online prepayment required before booking confirmation. Cash / Pay Later is not available.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              PrimaryButton(
                label: fare != null
                    ? 'Pay ₹${fare.totalAmount} & Confirm Booking'
                    : 'Pay Online & Confirm Booking',
                icon: Icons.lock_outline_rounded,
                backgroundColor: AppTheme.tealAccent,
                isLoading: bookingProvider.isSubmitting ||
                    bookingProvider.isProcessingPayment,
                onPressed: _submitBooking,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String step;
  final String title;

  const _SectionHeader({required this.step, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: AppTheme.navyPrimary,
          child: Text(
            step,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}

class _FarePreviewCard extends StatelessWidget {
  final FareEstimateModel? fare;
  final bool isLoading;

  const _FarePreviewCard({required this.fare, required this.isLoading});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.navyPrimary,
        borderRadius: BorderRadius.circular(14),
      ),
      child: isLoading
          ? const Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 12),
                Text(
                  'Calculating transparent fare...',
                  style: TextStyle(color: Colors.white, fontSize: 14),
                ),
              ],
            )
          : fare == null
              ? const Text(
                  'Fare preview unavailable.',
                  style: TextStyle(color: Colors.white70),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fare!.durationLabel,
                          style: const TextStyle(
                            color: Color(0xFFD9E2EC),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Base ₹${fare!.baseAmount} + Fee ₹${fare!.platformFee}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '₹${fare!.totalAmount}',
                      style: const TextStyle(
                        color: Color(0xFF5EEAD4),
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _GenderPrefTile extends StatelessWidget {
  final String label;
  final String? badge;
  final bool selected;
  final VoidCallback onTap;

  const _GenderPrefTile({
    required this.label,
    this.badge,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? AppTheme.tealSoft : AppTheme.surfaceWhite,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppTheme.tealAccent : AppTheme.borderSubtle,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppTheme.navyPrimary : AppTheme.textDark,
                ),
              ),
              if (badge != null) ...[
                const SizedBox(height: 3),
                Text(
                  badge!,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.tealAccent,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
