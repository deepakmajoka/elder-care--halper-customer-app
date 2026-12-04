import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/booking_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../auth/login_screen.dart';
import '../auth/profile_setup_screen.dart';
import 'booking_detail_screen.dart';
import 'create_booking_screen.dart';
import 'my_bookings_screen.dart';

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BookingProvider>().fetchMyBookings();
    });
  }

  Future<void> _openCreateBooking(String serviceType) async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CreateBookingScreen(initialServiceType: serviceType),
      ),
    );
    if (created == true && mounted) {
      setState(() => _selectedTab = 1);
      context.read<BookingProvider>().fetchMyBookings();
    }
  }

  Future<void> _logout() async {
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['CareBuddy Home', 'My Bookings', 'My Profile'];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_selectedTab]),
        actions: [
          if (_selectedTab == 1)
            IconButton(
              tooltip: 'Refresh',
              onPressed: () => context.read<BookingProvider>().fetchMyBookings(),
              icon: const Icon(Icons.refresh_rounded),
            ),
          IconButton(
            tooltip: 'Sign Out',
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedTab,
        children: [
          _HomeTab(
            onServiceTap: _openCreateBooking,
            onActiveBannerTap: () {
              final active = context.read<BookingProvider>().activeBookings;
              if (active.isNotEmpty) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => BookingDetailScreen(
                      bookingId: active.first.id,
                      initialBooking: active.first,
                    ),
                  ),
                );
              } else {
                setState(() => _selectedTab = 1);
              }
            },
          ),
          MyBookingsView(
            onBookHelperTap: () => _openCreateBooking('hospital_visit'),
          ),
          _ProfileTab(onLogout: _logout),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) {
          setState(() => _selectedTab = index);
          if (index == 1) {
            context.read<BookingProvider>().fetchMyBookings();
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'My Bookings',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  final void Function(String serviceType) onServiceTap;
  final VoidCallback onActiveBannerTap;

  const _HomeTab({
    required this.onServiceTap,
    required this.onActiveBannerTap,
  });

  static const Map<String, IconData> _serviceIcons = {
    'hospital_visit': Icons.local_hospital_outlined,
    'shopping_helper': Icons.shopping_bag_outlined,
    'bank_govt_work': Icons.account_balance_outlined,
    'medicine_errand': Icons.medication_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final activeBookings = context.watch<BookingProvider>().activeBookings;
    final displayName =
        (user?.fullName.isNotEmpty ?? false) ? user!.fullName : 'Friend';

    return RefreshIndicator(
      onRefresh: () => context.read<BookingProvider>().fetchMyBookings(),
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.navyPrimary,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Namaste, $displayName',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  user?.address.formatted.isNotEmpty == true
                      ? user!.address.formatted
                      : 'Book trusted CareBuddy helpers for parents or yourself',
                  style: const TextStyle(
                    color: Color(0xFFD9E2EC),
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          if (activeBookings.isNotEmpty) ...[
            const SizedBox(height: 16),
            _ActiveBookingBanner(
              booking: activeBookings.first,
              totalActive: activeBookings.length,
              onTap: onActiveBannerTap,
            ),
          ],
          const SizedBox(height: 22),
          Text(
            'How can CareBuddy help today?',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          ...ServiceOption.all.map(
            (service) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _ServiceCard(
                service: service,
                icon: _serviceIcons[service.key] ?? Icons.volunteer_activism,
                onTap: () => onServiceTap(service.key),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveBookingBanner extends StatelessWidget {
  final BookingModel booking;
  final int totalActive;
  final VoidCallback onTap;

  const _ActiveBookingBanner({
    required this.booking,
    required this.totalActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final service = ServiceOption.byKey(booking.serviceType);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.tealSoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.tealAccent.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.directions_walk_rounded,
              color: AppTheme.tealAccent,
              size: 30,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Active: ${booking.bookingCode} • ${booking.readableStatus}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navyPrimary,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${service.shortTitle} for ${booking.beneficiaryDetails.name}'
                    '${totalActive > 1 ? ' (+${totalActive - 1} more)' : ''}',
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: AppTheme.navyPrimary,
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final ServiceOption service;
  final IconData icon;
  final VoidCallback onTap;

  const _ServiceCard({
    required this.service,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.tealSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 32, color: AppTheme.tealAccent),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 18,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      service.subtitle,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.tealSoft,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Starts at ${service.startingPrice}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.tealAccent,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Book Now →',
                          style: TextStyle(
                            color: AppTheme.navyPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileTab extends StatelessWidget {
  final VoidCallback onLogout;

  const _ProfileTab({required this.onLogout});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 28,
                      backgroundColor: AppTheme.tealSoft,
                      child: Icon(
                        Icons.person_rounded,
                        size: 32,
                        color: AppTheme.tealAccent,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.fullName.isNotEmpty == true
                                ? user!.fullName
                                : 'CareBuddy Member',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(
                            user?.phone ?? '',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                if (user?.email?.isNotEmpty == true)
                  Text('Email: ${user!.email}'),
                if (user?.gender?.isNotEmpty == true)
                  Text('Gender: ${user!.gender}'),
                if (user?.age != null) Text('Age: ${user!.age}'),
                if (user?.address.formatted.isNotEmpty == true)
                  Text('Address: ${user!.address.formatted}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
            );
          },
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Edit Profile & Address'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onLogout,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 52),
            foregroundColor: AppTheme.coralDanger,
            side: const BorderSide(color: AppTheme.coralDanger),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Sign Out'),
        ),
      ],
    );
  }
}
