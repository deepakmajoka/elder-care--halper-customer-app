import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/booking_model.dart';
import '../providers/booking_provider.dart';
import 'error_banner.dart';
import 'primary_button.dart';

Future<bool> showReviewModal(
  BuildContext context, {
  required BookingModel booking,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _ReviewModal(booking: booking),
  );
  return result == true;
}

class _ReviewModal extends StatefulWidget {
  final BookingModel booking;

  const _ReviewModal({required this.booking});

  @override
  State<_ReviewModal> createState() => _ReviewModalState();
}

class _ReviewModalState extends State<_ReviewModal> {
  int _rating = 5;
  final _feedbackCtrl = TextEditingController();
  String? _localError;

  @override
  void dispose() {
    _feedbackCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final provider = context.read<BookingProvider>();
    final ok = await provider.submitReview(
      bookingId: widget.booking.id,
      rating: _rating,
      feedback: _feedbackCtrl.text,
    );

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _localError = provider.errorMessage ?? 'Failed to submit review.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = context.watch<BookingProvider>().isSubmittingReview;
    final companionName =
        widget.booking.assignedCompanion?.fullName ?? 'your companion';

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 22,
          right: 22,
          top: 22,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rate $companionName',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'How was your CareBuddy experience for ${widget.booking.bookingCode}?',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            if (_localError != null) ...[
              ErrorBanner(message: _localError!),
              const SizedBox(height: 12),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                final starValue = index + 1;
                final filled = starValue <= _rating;
                return IconButton(
                  onPressed: isSubmitting
                      ? null
                      : () => setState(() => _rating = starValue),
                  iconSize: 42,
                  icon: Icon(
                    filled ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: filled ? AppTheme.amberWarm : AppTheme.borderSubtle,
                  ),
                );
              }),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _feedbackCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Feedback (Optional)',
                hintText: 'e.g. Very patient and helpful at the hospital',
              ),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Submit $_rating★ Review',
              icon: Icons.thumb_up_alt_outlined,
              backgroundColor: AppTheme.tealAccent,
              isLoading: isSubmitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
