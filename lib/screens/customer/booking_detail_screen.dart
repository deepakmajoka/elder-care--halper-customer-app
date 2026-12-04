import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/api_constants.dart';
import '../../core/network/booking_socket_service.dart';
import '../../core/services/location_service.dart';
import '../../core/theme/app_theme.dart';
import '../../models/booking_model.dart';
import '../../models/user_model.dart';
import '../../providers/booking_provider.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/proof_photo_viewer.dart';
import '../../widgets/review_modal.dart';

class BookingDetailScreen extends StatefulWidget {
  final String bookingId;
  final BookingModel? initialBooking;

  const BookingDetailScreen({
    super.key,
    required this.bookingId,
    this.initialBooking,
  });

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  final BookingSocketService _socketService = BookingSocketService();
  bool _socketConnected = false;
  bool _reviewPromptShown = false;

  static const List<_StepInfo> _journeySteps = [
    _StepInfo('assigned', 'Companion Assigned'),
    _StepInfo('companion_on_way', 'On the Way to Pickup'),
    _StepInfo('reached_pickup', 'Reached Pickup'),
    _StepInfo('reached_hospital_or_market', 'At Hospital / Market'),
    _StepInfo('consultation_or_shopping_done', 'Visit / Shopping Done'),
    _StepInfo('completed', 'Completed & Dropped Safely'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAndSubscribe();
    });
  }

  Future<void> _loadAndSubscribe() async {
    final provider = context.read<BookingProvider>();
    await provider.fetchLiveStatus(widget.bookingId);
    if (!mounted) return;

    _socketService.connectAndJoin(
      bookingId: widget.bookingId,
      onConnectionChanged: (connected) {
        if (mounted) {
          setState(() => _socketConnected = connected);
        }
      },
      onBookingUpdated: (payload) {
        if (!mounted) return;
        provider.applySocketUpdate(payload);
        final newStatus = (payload['status'] ?? '').toString();
        final current = provider.selectedBooking;
        if (newStatus == 'completed' &&
            current != null &&
            !current.isReviewed &&
            !_reviewPromptShown) {
          _reviewPromptShown = true;
          _openReviewModal(current);
        }
      },
      onPartnerLocationUpdate: (payload) {
        if (!mounted) return;
        provider.applyPartnerLocationUpdate(payload);
      },
      onSosAlert: (payload) {
        if (!mounted) return;
        final msg = (payload['message'] ?? 'Emergency SOS triggered!').toString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('SOS ALERT: $msg'),
            backgroundColor: AppTheme.coralDanger,
            duration: const Duration(seconds: 6),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _socketService.disconnect();
    super.dispose();
  }

  Future<void> _callCompanion(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    try {
      final launched = await launchUrl(uri);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Call $phone directly from your phone.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Companion Phone: $phone')),
        );
      }
    }
  }

  Future<void> _shareTripOnWhatsApp(BookingModel booking) async {
    final service = ServiceOption.byKey(booking.serviceType);
    final companion = booking.assignedCompanion;
    final compName = companion != null && companion.fullName.isNotEmpty
        ? companion.fullName
        : 'Pending Assignment';
    final compPhone = companion?.phone ?? 'N/A';
    final verifiedLabel = companion != null && companion.isGovtVerified
        ? '✓ Govt Aadhaar Verified'
        : 'Verification Pending';
    final destText = [
      booking.destinationLocation.name,
      booking.destinationLocation.address,
    ].where((e) => e.trim().isNotEmpty).join(', ');

    final message = StringBuffer()
      ..writeln('*CareBuddy Trip Safety Details*')
      ..writeln('Booking ID: ${booking.bookingCode}')
      ..writeln(
        'Beneficiary: ${booking.beneficiaryDetails.name} (${booking.beneficiaryDetails.relation})',
      )
      ..writeln('Service: ${service.title}')
      ..writeln('Status: ${booking.readableStatus}')
      ..writeln('Companion: $compName ($compPhone)')
      ..writeln('Verification: $verifiedLabel')
      ..writeln('Pickup: ${booking.pickupLocation.address}');

    if (destText.isNotEmpty) {
      message.writeln('Destination: $destText');
    }
    if (booking.lastPartnerLocation != null) {
      final loc = booking.lastPartnerLocation!;
      final label = loc.locationText.isNotEmpty
          ? loc.locationText
          : '${loc.lat.toStringAsFixed(4)}, ${loc.lng.toStringAsFixed(4)}';
      message.writeln('Live Helper Location: $label');
    }

    final waUrl = Uri.parse(
      'https://wa.me/?text=${Uri.encodeComponent(message.toString())}',
    );

    final launched = await launchUrl(
      waUrl,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open WhatsApp on this device.'),
        ),
      );
    }
  }

  Future<void> _confirmAndTriggerSos(BookingModel booking) async {
    final msgCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.sos_rounded, color: AppTheme.coralDanger, size: 28),
            SizedBox(width: 8),
            Text('Emergency SOS'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This immediately sends a HIGH-priority safety alert with GPS location to family and the CareBuddy safety desk.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: msgCtrl,
              decoration: const InputDecoration(
                labelText: 'Emergency Note (optional)',
                hintText: 'e.g. Need urgent medical assistance',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(120, 46),
              backgroundColor: AppTheme.coralDanger,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Send SOS'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final lat = booking.pickupLocation.lat ?? 28.5245;
    final lng = booking.pickupLocation.lng ?? 77.2066;

    final ok = await context.read<BookingProvider>().triggerSos(
          bookingId: booking.id,
          lat: lat,
          lng: lng,
          address: booking.pickupLocation.address,
          message: msgCtrl.text.trim().isEmpty
              ? 'Emergency SOS triggered from CareBuddy!'
              : msgCtrl.text.trim(),
        );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'SOS alert broadcasted! Safety team & family notified.'
              : (context.read<BookingProvider>().errorMessage ??
                  'Could not send SOS.'),
        ),
        backgroundColor: ok ? AppTheme.coralDanger : AppTheme.navyPrimary,
      ),
    );
  }

  Future<void> _openReviewModal(BookingModel booking) async {
    final reviewed = await showReviewModal(context, booking: booking);
    if (reviewed && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Thank you! Your review has been submitted.'),
          backgroundColor: AppTheme.successGreen,
        ),
      );
    }
  }

  Future<void> _handlePayOvertime(BookingModel booking) async {
    final provider = context.read<BookingProvider>();
    final updated = await provider.payOvertime(booking.id);
    if (!mounted) return;

    if (updated == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Could not complete overtime payment.',
          ),
          backgroundColor: AppTheme.coralDanger,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Overtime balance of ₹${updated.overtimeAmount} paid! Trip completed safely.',
        ),
        backgroundColor: AppTheme.successGreen,
      ),
    );

    if (updated.status == 'completed' &&
        !updated.isReviewed &&
        !_reviewPromptShown) {
      _reviewPromptShown = true;
      await _openReviewModal(updated);
    }
  }

  int _stepIndexForStatus(String status) {
    if (status == 'in_progress') return 3;
    if (status == 'awaiting_overtime_payment') return 4;
    return _journeySteps.indexWhere((s) => s.key == status);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BookingProvider>();
    final booking = provider.selectedBooking?.id == widget.bookingId
        ? provider.selectedBooking!
        : widget.initialBooking;

    if (provider.isLoadingDetail && booking == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Live Visit Tracking')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (booking == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Live Visit Tracking')),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: ErrorBanner(
            message: provider.errorMessage ?? 'Could not load booking details.',
          ),
        ),
      );
    }

    final service = ServiceOption.byKey(booking.serviceType);
    final companion = booking.assignedCompanion;
    final currentStepIdx = _stepIndexForStatus(booking.status);
    final proofUpdates = booking.timelineUpdates
        .where((u) => u.photoUrl.trim().isNotEmpty)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Track ${booking.bookingCode}'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              avatar: Icon(
                Icons.circle,
                size: 10,
                color: _socketConnected
                    ? AppTheme.successGreen
                    : AppTheme.amberWarm,
              ),
              label: Text(
                _socketConnected ? 'Live' : 'Syncing',
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              backgroundColor: AppTheme.tealSoft,
              side: BorderSide.none,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => provider.fetchLiveStatus(widget.bookingId),
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              if (provider.errorMessage != null) ...[
                ErrorBanner(
                  message: provider.errorMessage!,
                  onDismiss: provider.clearError,
                ),
                const SizedBox(height: 14),
              ],
              _SummaryHeaderCard(booking: booking, service: service),
              if (booking.status == 'awaiting_overtime_payment' ||
                  (booking.overtimeAmount > 0 &&
                      booking.overtimePaymentStatus == 'pending')) ...[
                const SizedBox(height: 14),
                _OvertimeBillSummaryCard(
                  booking: booking,
                  isProcessing: provider.isProcessingPayment,
                  onPayOvertime: () => _handlePayOvertime(booking),
                ),
              ] else if (booking.status == 'completed' &&
                  booking.overtimeAmount > 0) ...[
                const SizedBox(height: 14),
                _OvertimeSettledCard(booking: booking),
              ],
              if (booking.isStartPinVerified &&
                  booking.actualStartTime != null &&
                  booking.status != 'completed' &&
                  booking.status != 'cancelled' &&
                  booking.status != 'awaiting_overtime_payment') ...[
                const SizedBox(height: 14),
                _CustomerLiveElapsedCard(
                  startTime: booking.actualStartTime!,
                  bookedDurationMinutes: booking.bookedDurationMinutes,
                ),
              ],
              if ((booking.startPin.isNotEmpty || booking.dropPin.isNotEmpty) &&
                  booking.status != 'completed' &&
                  booking.status != 'cancelled') ...[
                const SizedBox(height: 14),
                _DualSecurityPinsCard(
                  startPin: booking.startPin,
                  isStartVerified: booking.isStartPinVerified,
                  dropPin: booking.dropPin,
                  isDropVerified: booking.isDropPinVerified,
                ),
              ],
              const SizedBox(height: 14),
              _CompanionCard(
                companion: companion,
                onCall: companion != null
                    ? () => _callCompanion(companion.phone)
                    : null,
              ),
              if (booking.lastPartnerLocation != null &&
                  booking.isActiveTrip) ...[
                const SizedBox(height: 12),
                _LiveHelperLocationCard(
                  booking: booking,
                  location: booking.lastPartnerLocation!,
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () => _shareTripOnWhatsApp(booking),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF15803D),
                    side: const BorderSide(color: Color(0xFF22C55E), width: 1.5),
                    backgroundColor: const Color(0xFFF0FDF4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.share_rounded),
                  label: const Text(
                    'Share Trip on WhatsApp',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
              ),
              if (booking.status == 'completed' && !booking.isReviewed) ...[
                const SizedBox(height: 16),
                Card(
                  color: AppTheme.tealSoft,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: AppTheme.amberWarm,
                          size: 34,
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Trip Completed Safely!',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                  color: AppTheme.navyPrimary,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Share a rating & review for your companion.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () => _openReviewModal(booking),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(96, 44),
                            backgroundColor: AppTheme.tealAccent,
                          ),
                          child: const Text('Rate Now'),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else if (booking.isReviewed) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.successGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.check_circle, color: AppTheme.successGreen),
                      SizedBox(width: 8),
                      Text(
                        'Thank you! You have reviewed this visit.',
                        style: TextStyle(
                          color: AppTheme.successGreen,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Text(
                'Visit Progress',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: List.generate(_journeySteps.length, (i) {
                      final step = _journeySteps[i];
                      final isDone = currentStepIdx >= i;
                      final isCurrent = currentStepIdx == i;
                      return _MilestoneRow(
                        label: step.label,
                        isDone: isDone,
                        isCurrent: isCurrent,
                        isLast: i == _journeySteps.length - 1,
                      );
                    }),
                  ),
                ),
              ),
              if (proofUpdates.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  'Prescriptions & Bills (${proofUpdates.length})',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 120,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: proofUpdates.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final item = proofUpdates[index];
                      return _ProofThumbnail(
                        photoUrl: item.photoUrl,
                        caption: item.message,
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Text(
                'Activity Timeline',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              if (booking.timelineUpdates.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Waiting for companion updates. Updates appear here in real time.',
                      style: TextStyle(color: AppTheme.textMuted),
                    ),
                  ),
                )
              else
                ...booking.timelineUpdates.reversed.map(
                  (update) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _TimelineUpdateCard(update: update),
                  ),
                ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
      bottomNavigationBar: booking.isActiveTrip
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                child: SizedBox(
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: provider.isSendingSos
                        ? null
                        : () => _confirmAndTriggerSos(booking),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.coralDanger,
                      foregroundColor: Colors.white,
                    ),
                    icon: provider.isSendingSos
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.sos_rounded, size: 24),
                    label: const Text(
                      'EMERGENCY SOS',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

class _StepInfo {
  final String key;
  final String label;
  const _StepInfo(this.key, this.label);
}

class _SummaryHeaderCard extends StatelessWidget {
  final BookingModel booking;
  final ServiceOption service;

  const _SummaryHeaderCard({required this.booking, required this.service});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.navyPrimary,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                booking.readableStatus,
                style: const TextStyle(
                  color: Color(0xFF5EEAD4),
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              Text(
                '₹${booking.pricing.totalAmount}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            service.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'For: ${booking.beneficiaryDetails.name} (${booking.beneficiaryDetails.relation}) • ${booking.timeSlot}',
            style: const TextStyle(color: Color(0xFFD9E2EC), fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            'Pickup: ${booking.pickupLocation.address}',
            style: const TextStyle(color: Color(0xFFD9E2EC), fontSize: 13),
          ),
          if (booking.destinationLocation.name.isNotEmpty)
            Text(
              'Destination: ${booking.destinationLocation.name}',
              style: const TextStyle(color: Color(0xFFD9E2EC), fontSize: 13),
            ),
        ],
      ),
    );
  }
}

class _CompanionCard extends StatelessWidget {
  final UserModel? companion;
  final VoidCallback? onCall;

  const _CompanionCard({required this.companion, this.onCall});

  @override
  Widget build(BuildContext context) {
    if (companion == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.tealSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.hourglass_top_rounded,
                  color: AppTheme.tealAccent,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Finding a verified CareBuddy companion near your pickup location...',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final photoUrl = ApiConstants.resolveAssetUrl(companion!.profilePhoto);
    final compProfile = companion!.companionProfile;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppTheme.tealSoft,
              backgroundImage:
                  photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
              child: photoUrl.isEmpty
                  ? const Icon(
                      Icons.person_rounded,
                      size: 32,
                      color: AppTheme.tealAccent,
                    )
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          companion!.fullName.isNotEmpty
                              ? companion!.fullName
                              : 'Verified Companion',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      if (companion!.isGovtVerified) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.verified_rounded,
                          color: Color(0xFF1D9BF0),
                          size: 20,
                        ),
                      ],
                    ],
                  ),
                  if (companion!.isGovtVerified) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        '✓ Govt Aadhaar Verified',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1D4ED8),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    '${compProfile?.rating.toStringAsFixed(1) ?? '5.0'} ★  •  '
                    '${compProfile?.qualification.isNotEmpty == true ? compProfile!.qualification : 'Verified Helper'}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              onPressed: onCall,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(88, 44),
                backgroundColor: AppTheme.tealAccent,
              ),
              icon: const Icon(Icons.call_rounded, size: 18),
              label: const Text('Call'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DualSecurityPinsCard extends StatelessWidget {
  final String startPin;
  final bool isStartVerified;
  final String dropPin;
  final bool isDropVerified;

  const _DualSecurityPinsCard({
    required this.startPin,
    required this.isStartVerified,
    required this.dropPin,
    required this.isDropVerified,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.shield_outlined, color: AppTheme.navyPrimary, size: 22),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  '2-Step Trip Security PINs',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                    color: AppTheme.navyPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (startPin.isNotEmpty)
            _PinBadgeTile(
              title: isStartVerified
                  ? 'Start PIN Verified ✓'
                  : 'Start PIN (Share at Pickup)',
              subtitle: isStartVerified
                  ? 'Companion verified Start PIN and began the service.'
                  : 'Share only when your CareBuddy reaches your pickup location.',
              pin: startPin,
              isVerified: isStartVerified,
              accentColor: const Color(0xFFD97706),
              softBgColor: const Color(0xFFFFFBEB),
            ),
          if (startPin.isNotEmpty && dropPin.isNotEmpty)
            const SizedBox(height: 10),
          if (dropPin.isNotEmpty)
            _PinBadgeTile(
              title: isDropVerified
                  ? 'Drop PIN Verified ✓'
                  : 'Drop PIN (Share ONLY after reaching home safely)',
              subtitle: isDropVerified
                  ? 'Drop-off PIN verified safely.'
                  : 'Do NOT share early. Give this PIN only once the beneficiary reaches home safely.',
              pin: dropPin,
              isVerified: isDropVerified,
              accentColor: AppTheme.navyPrimary,
              softBgColor: const Color(0xFFEFF6FF),
            ),
        ],
      ),
    );
  }
}

class _PinBadgeTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String pin;
  final bool isVerified;
  final Color accentColor;
  final Color softBgColor;

  const _PinBadgeTile({
    required this.title,
    required this.subtitle,
    required this.pin,
    required this.isVerified,
    required this.accentColor,
    required this.softBgColor,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isVerified ? const Color(0xFFECFDF5) : softBgColor;
    final borderColor = isVerified ? const Color(0xFF10B981) : accentColor;
    final titleColor = isVerified ? const Color(0xFF065F46) : accentColor;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.3),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: isVerified
                        ? const Color(0xFF047857)
                        : const Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isVerified ? const Color(0xFF047857) : AppTheme.navyPrimary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              pin.split('').join(' '),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomerLiveElapsedCard extends StatefulWidget {
  final DateTime startTime;
  final int bookedDurationMinutes;

  const _CustomerLiveElapsedCard({
    required this.startTime,
    required this.bookedDurationMinutes,
  });

  @override
  State<_CustomerLiveElapsedCard> createState() =>
      _CustomerLiveElapsedCardState();
}

class _CustomerLiveElapsedCardState extends State<_CustomerLiveElapsedCard> {
  Timer? _timer;
  late Duration _elapsed;

  @override
  void initState() {
    super.initState();
    _elapsed = _computeElapsed();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _elapsed = _computeElapsed());
    });
  }

  @override
  void didUpdateWidget(covariant _CustomerLiveElapsedCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.startTime != widget.startTime) {
      _elapsed = _computeElapsed();
    }
  }

  Duration _computeElapsed() {
    final diff = DateTime.now().difference(widget.startTime);
    return diff.isNegative ? Duration.zero : diff;
  }

  String _formatHoursMinutes(int totalMinutes) {
    final hours = (totalMinutes ~/ 60).toString().padLeft(2, '0');
    final mins = (totalMinutes % 60).toString().padLeft(2, '0');
    return '${hours}h ${mins}m';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final elapsedMinutes = _elapsed.inMinutes;
    final secs = (_elapsed.inSeconds % 60).toString().padLeft(2, '0');
    final bookedMinutes =
        widget.bookedDurationMinutes > 0 ? widget.bookedDurationMinutes : 120;
    final graceLimitMinutes = bookedMinutes + 15;
    final isOvertime = elapsedMinutes > graceLimitMinutes;
    final isInGrace =
        elapsedMinutes > bookedMinutes && elapsedMinutes <= graceLimitMinutes;

    final Color bgColor;
    final Color borderColor;
    final Color textColor;
    if (isOvertime) {
      bgColor = const Color(0xFFFEF2F2);
      borderColor = const Color(0xFFEF4444);
      textColor = const Color(0xFFB91C1C);
    } else if (isInGrace) {
      bgColor = const Color(0xFFFFFBEB);
      borderColor = const Color(0xFFF59E0B);
      textColor = const Color(0xFFB45309);
    } else {
      bgColor = const Color(0xFFF0FDFA);
      borderColor = const Color(0xFF0D9488);
      textColor = const Color(0xFF0F766E);
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.timer_rounded, color: textColor, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Live Trip Timer: ${_formatHoursMinutes(elapsedMinutes)}:${secs}s / ${_formatHoursMinutes(bookedMinutes)} booked',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isOvertime
                ? 'Overtime active (+${elapsedMinutes - bookedMinutes} mins over booked time). Extra time is billed at ₹99 per extra 30 mins.'
                : 'Includes 15-minute grace period after booked package hours • ₹99 per extra 30 mins thereafter.',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _OvertimeBillSummaryCard extends StatelessWidget {
  final BookingModel booking;
  final bool isProcessing;
  final VoidCallback onPayOvertime;

  const _OvertimeBillSummaryCard({
    required this.booking,
    required this.isProcessing,
    required this.onPayOvertime,
  });

  String _formatTime(DateTime? dt) {
    if (dt == null) return '—';
    final local = dt.toLocal();
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final min = local.minute.toString().padLeft(2, '0');
    final amPm = local.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$min $amPm';
  }

  @override
  Widget build(BuildContext context) {
    final actualMins = booking.actualDurationMinutes ?? 0;

    return Card(
      color: const Color(0xFFFFFBEB),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFF59E0B), width: 1.6),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.receipt_long_rounded, color: Color(0xFFD97706)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Overtime Bill Summary',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16.5,
                      color: Color(0xFF92400E),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Start: ${_formatTime(booking.actualStartTime)}  •  Drop: ${_formatTime(booking.actualEndTime)}',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
                color: Color(0xFF78350F),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Actual Duration: $actualMins mins (Booked: ${booking.bookedDurationMinutes} mins + 15-min grace)',
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF78350F),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Extra Time Billed: ${booking.extraMinutesBilled} mins (@ ₹99 / 30 mins) = ₹${booking.overtimeAmount}',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: Color(0xFFB45309),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: isProcessing ? null : onPayOvertime,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD97706),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: isProcessing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.payment_rounded),
                label: Text(
                  isProcessing
                      ? 'Settling Overtime...'
                      : 'Pay Overtime Balance (₹${booking.overtimeAmount})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OvertimeSettledCard extends StatelessWidget {
  final BookingModel booking;

  const _OvertimeSettledCard({required this.booking});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF10B981)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: Color(0xFF047857)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Overtime Settled (₹${booking.overtimeAmount} for +${booking.extraMinutesBilled} mins) • Total Paid: ₹${booking.pricing.totalAmount}',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: Color(0xFF065F46),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveHelperLocationCard extends StatelessWidget {
  final BookingModel booking;
  final PartnerLocationModel location;

  const _LiveHelperLocationCard({
    required this.booking,
    required this.location,
  });

  String _formatUpdatedAt(DateTime? dt) {
    if (dt == null) return 'Just now';
    final diff = DateTime.now().difference(dt.toLocal());
    if (diff.inSeconds < 15) return 'Just now';
    if (diff.inMinutes < 1) return '${diff.inSeconds}s ago';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    final local = dt.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final targetLat = booking.pickupLocation.lat ??
        (booking.pickupCoords?.length == 2 ? booking.pickupCoords![1] : null);
    final targetLng = booking.pickupLocation.lng ??
        (booking.pickupCoords?.length == 2 ? booking.pickupCoords![0] : null);

    double? distanceKm;
    if (targetLat != null && targetLng != null) {
      distanceKm = CustomerLocationService.distanceKmBetween(
        location.lat,
        location.lng,
        targetLat,
        targetLng,
      );
    }

    final placeText = location.locationText.isNotEmpty
        ? location.locationText
        : [location.city, location.state]
            .where((s) => s.trim().isNotEmpty)
            .join(', ');

    return Card(
      color: const Color(0xFFF0FDFA),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.tealAccent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.navigation_rounded,
                color: AppTheme.tealAccent,
                size: 26,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Live Helper Location',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    placeText.isNotEmpty
                        ? placeText
                        : 'GPS: ${location.lat.toStringAsFixed(4)}, ${location.lng.toStringAsFixed(4)}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Updated ${_formatUpdatedAt(location.updatedAt)}'
                    '${distanceKm != null ? ' • ${distanceKm.toStringAsFixed(1)} km from pickup' : ''}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  final String label;
  final bool isDone;
  final bool isCurrent;
  final bool isLast;

  const _MilestoneRow({
    required this.label,
    required this.isDone,
    required this.isCurrent,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final Color color = isDone ? AppTheme.tealAccent : AppTheme.borderSubtle;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Icon(
              isDone
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: color,
              size: 22,
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 22,
                color: isDone ? AppTheme.tealAccent : AppTheme.borderSubtle,
              ),
          ],
        ),
        const SizedBox(width: 12),
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w500,
              color: isDone ? AppTheme.navyPrimary : AppTheme.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProofThumbnail extends StatelessWidget {
  final String photoUrl;
  final String caption;

  const _ProofThumbnail({required this.photoUrl, required this.caption});

  @override
  Widget build(BuildContext context) {
    final fullUrl = ApiConstants.resolveAssetUrl(photoUrl);

    return GestureDetector(
      onTap: () => ProofPhotoViewer.open(
        context,
        photoUrl: photoUrl,
        caption: caption,
      ),
      child: Container(
        width: 110,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderSubtle),
          color: AppTheme.surfaceWhite,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              fullUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Center(
                child: Icon(Icons.image_outlined, color: AppTheme.textMuted),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                color: Colors.black54,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  caption.isNotEmpty ? caption : 'Proof',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineUpdateCard extends StatelessWidget {
  final TimelineUpdateModel update;

  const _TimelineUpdateCard({required this.update});

  String _formatTime(DateTime? dt) {
    if (dt == null) return '';
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = update.photoUrl.trim().isNotEmpty;
    final fullPhotoUrl = ApiConstants.resolveAssetUrl(update.photoUrl);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  update.status.replaceAll('_', ' ').toUpperCase(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.tealAccent,
                  ),
                ),
                Text(
                  _formatTime(update.timestamp),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              update.message,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            if (hasPhoto) ...[
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => ProofPhotoViewer.open(
                  context,
                  photoUrl: update.photoUrl,
                  caption: update.message,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 160,
                    width: double.infinity,
                    child: Image.network(
                      fullPhotoUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: AppTheme.backgroundLight,
                        alignment: Alignment.center,
                        child: const Text('Tap to view uploaded proof'),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
