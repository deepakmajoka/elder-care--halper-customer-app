import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/booking_model.dart';
import '../providers/booking_provider.dart';
import 'error_banner.dart';
import 'primary_button.dart';

Future<VerifiedPaymentResult?> showMockPaymentSheet(
  BuildContext context, {
  required String serviceType,
  required String durationType,
}) async {
  return showModalBottomSheet<VerifiedPaymentResult?>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _MockPaymentSheet(
      serviceType: serviceType,
      durationType: durationType,
    ),
  );
}

class _MockPaymentSheet extends StatefulWidget {
  final String serviceType;
  final String durationType;

  const _MockPaymentSheet({
    required this.serviceType,
    required this.durationType,
  });

  @override
  State<_MockPaymentSheet> createState() => _MockPaymentSheetState();
}

class _MockPaymentSheetState extends State<_MockPaymentSheet> {
  PaymentOrderModel? _order;
  String? _localError;
  bool _initializing = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initOrder());
  }

  Future<void> _initOrder() async {
    final provider = context.read<BookingProvider>();
    final order = await provider.createPaymentOrder(
      serviceType: widget.serviceType,
      durationType: widget.durationType,
    );
    if (!mounted) return;
    setState(() {
      _order = order;
      _initializing = false;
      if (order == null) {
        _localError = provider.errorMessage ?? 'Could not initialize payment.';
      }
    });
  }

  Future<void> _completePayment() async {
    final order = _order;
    if (order == null) return;

    final provider = context.read<BookingProvider>();
    final mockPaymentId = 'pay_mock_${DateTime.now().millisecondsSinceEpoch}';

    final verified = await provider.verifyCheckoutPayment(
      razorpayOrderId: order.orderId,
      razorpayPaymentId: mockPaymentId,
      razorpaySignature: 'mock_signature',
    );

    if (!mounted) return;
    if (verified != null) {
      Navigator.of(context).pop(verified);
    } else {
      setState(() {
        _localError = provider.errorMessage ?? 'Payment verification failed.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isProcessing = context.watch<BookingProvider>().isProcessingPayment;
    final service = ServiceOption.byKey(widget.serviceType);
    final duration = DurationOption.byKey(widget.durationType);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 22,
          right: 22,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.tealSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    color: AppTheme.tealAccent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Online Checkout (Mandatory)',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.navyPrimary,
                        ),
                      ),
                      Text(
                        '${service.shortTitle} • ${duration.label}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (_localError != null) ...[
              ErrorBanner(message: _localError!),
              const SizedBox(height: 14),
            ],
            if (_initializing)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_order != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Online Payable',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textDark,
                          ),
                        ),
                        Text(
                          '₹${_order!.amountInInr}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navyPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Order ID: ${_order!.orderId}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'UPI / Card / NetBanking (${_order!.mode.toUpperCase()} Mode)',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.tealAccent,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Pay ₹${_order!.amountInInr} Now',
                icon: Icons.check_circle_outline_rounded,
                backgroundColor: AppTheme.tealAccent,
                isLoading: isProcessing,
                onPressed: _completePayment,
              ),
            ],
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: TextButton(
                onPressed:
                    isProcessing ? null : () => Navigator.of(context).pop(null),
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.textMuted,
                ),
                child: const Text(
                  'Cancel Payment',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
