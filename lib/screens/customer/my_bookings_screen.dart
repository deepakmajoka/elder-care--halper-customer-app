import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/booking_model.dart';
import '../../providers/booking_provider.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/mock_payment_sheet.dart';
import 'booking_detail_screen.dart';

class MyBookingsView extends StatelessWidget {
  final VoidCallback? onBookHelperTap;

  const MyBookingsView({super.key, this.onBookHelperTap});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BookingProvider>();

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            color: AppTheme.surfaceWhite,
            child: const TabBar(
              labelColor: AppTheme.navyPrimary,
              unselectedLabelColor: AppTheme.textMuted,
              indicatorColor: AppTheme.tealAccent,
              labelStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              tabs: [
                Tab(text: 'Active'),
                Tab(text: 'Past'),
              ],
            ),
          ),
          if (provider.errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: ErrorBanner(
                message: provider.errorMessage!,
                onDismiss: provider.clearError,
              ),
            ),
          Expanded(
            child: TabBarView(
              children: [
                _BookingListTab(
                  bookings: provider.activeBookings,
                  isLoading: provider.isLoadingBookings,
                  emptyMessage: 'No active bookings right now.',
                  onRefresh: provider.fetchMyBookings,
                  onBookHelperTap: onBookHelperTap,
                ),
                _BookingListTab(
                  bookings: provider.pastBookings,
                  isLoading: provider.isLoadingBookings,
                  emptyMessage: 'No past bookings yet.',
                  onRefresh: provider.fetchMyBookings,
                  onBookHelperTap: onBookHelperTap,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingListTab extends StatelessWidget {
  final List<BookingModel> bookings;
  final bool isLoading;
  final String emptyMessage;
  final Future<void> Function() onRefresh;
  final VoidCallback? onBookHelperTap;

  const _BookingListTab({
    required this.bookings,
    required this.isLoading,
    required this.emptyMessage,
    required this.onRefresh,
    this.onBookHelperTap,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading && bookings.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (bookings.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          padding: const EdgeInsets.all(32),
          children: [
            const SizedBox(height: 48),
            const Icon(
              Icons.event_note_outlined,
              size: 58,
              color: AppTheme.textMuted,
            ),
            const SizedBox(height: 14),
            Text(
              emptyMessage,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (onBookHelperTap != null) ...[
              const SizedBox(height: 18),
              Center(
                child: ElevatedButton.icon(
                  onPressed: onBookHelperTap,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(200, 48),
                    backgroundColor: AppTheme.tealAccent,
                  ),
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text('Book a Companion'),
                ),
              ),
            ],
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: bookings.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) => _BookingCard(booking: bookings[index]),
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final BookingModel booking;

  const _BookingCard({required this.booking});

  Future<void> _confirmCancel(BuildContext context) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Cancel ${booking.bookingCode}?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Paid bookings are automatically marked for refund when cancelled before pickup.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Reason (optional)',
                hintText: 'e.g. Plan changed',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep Booking'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(110, 44),
              backgroundColor: AppTheme.coralDanger,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final reason = reasonCtrl.text.trim().isEmpty
        ? 'Cancelled by customer'
        : reasonCtrl.text.trim();

    final ok = await context.read<BookingProvider>().cancelBooking(
          bookingId: booking.id,
          reason: reason,
        );
    if (!context.mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Booking ${booking.bookingCode} cancelled.')),
      );
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '';
    final local = dt.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    final service = ServiceOption.byKey(booking.serviceType);
    final isCancelled = booking.status == 'cancelled';
    final isCompleted = booking.status == 'completed';

    final Color statusColor = isCancelled
        ? AppTheme.coralDanger
        : isCompleted
            ? AppTheme.successGreen
            : AppTheme.tealAccent;

    return Card(
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => BookingDetailScreen(
                bookingId: booking.id,
                initialBooking: booking,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.navyPrimary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      booking.bookingCode,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navyPrimary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      booking.readableStatus,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                service.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'For: ${booking.beneficiaryDetails.name} (${booking.beneficiaryDetails.relation})',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 4),
              Text(
                '${_formatDate(booking.scheduledDate)} • ${booking.timeSlot}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Pickup: ${booking.pickupLocation.address}',
                style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
              ),
              if (booking.destinationLocation.name.isNotEmpty)
                Text(
                  'Destination: ${booking.destinationLocation.name}',
                  style:
                      const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                ),
              if (booking.assignedCompanion != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.tealSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        size: 18,
                        color: AppTheme.tealAccent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Helper: ${booking.assignedCompanion!.fullName} • ${booking.assignedCompanion!.phone}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppTheme.navyPrimary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const Divider(height: 22),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Text(
                    '₹${booking.pricing.totalAmount} • ${booking.pricing.paymentStatus.toUpperCase()}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  Wrap(
                    spacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (!booking.isPaid && !isCancelled)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: OutlinedButton(
                            onPressed: () async {
                              await showMockPaymentSheet(
                                context,
                                booking: booking,
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.tealAccent,
                              side: const BorderSide(color: AppTheme.tealAccent),
                            ),
                            child: const Text('Pay Now'),
                          ),
                        ),
                      if (booking.isCancellable)
                        TextButton(
                          onPressed: () => _confirmCancel(context),
                          style: TextButton.styleFrom(
                            foregroundColor: AppTheme.coralDanger,
                          ),
                          child: const Text('Cancel'),
                        ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => BookingDetailScreen(
                                bookingId: booking.id,
                                initialBooking: booking,
                              ),
                            ),
                          );
                        },
                        child: Text(
                          booking.status == 'completed' || isCancelled
                              ? 'Details →'
                              : 'Track Live →',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
