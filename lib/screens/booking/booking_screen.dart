import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/firestore_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/booking_model.dart';
import '../../widgets/booking_card.dart';
import '../../widgets/nexvolt_ui.dart';

class BookingScreen extends StatelessWidget {
  const BookingScreen({super.key, this.repository, this.bookingExtra});

  final AppRepository? repository;
  final Map<String, dynamic>? bookingExtra;

  String _formatDateTime(DateTime dt) {
    final y = dt.year;
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  void _proceedToPayment(BuildContext context, BookingModel booking) {
    final extra = <String, dynamic>{
      'bookingId': booking.id,
      'stationName': booking.stationName,
      'scheduledAt': booking.scheduledAt,
      'amountLkr': booking.amountLkr,
      if (bookingExtra?['chargerType'] != null)
        'chargerType': bookingExtra!['chargerType'],
    };
    context.push('/payment', extra: extra);
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Booking'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Upcoming'),
              Tab(text: 'History'),
            ],
          ),
          actions: [
            IconButton(
              onPressed: () => context.push('/booking-history'),
              icon: const Icon(Icons.receipt_long_outlined),
              tooltip: 'Booking History',
            ),
            IconButton(
              onPressed: () => context.push('/stations'),
              icon: const Icon(Icons.add_circle_outline),
              tooltip: 'Book New Slot',
            ),
          ],
        ),
        body: ResponsiveContentContainer(
          child: StreamBuilder<List<BookingModel>>(
            stream: repository?.watchBookings() ??
                Stream<List<BookingModel>>.value(const []),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const EmptyStateView(
                  icon: Icons.cloud_off_rounded,
                  title: 'Unable to load bookings',
                  subtitle: 'Check your connection and try again.',
                );
              }

              final all = snapshot.data ?? const <BookingModel>[];
              final upcoming = all
                  .where((b) => b.status.toLowerCase() == 'reserved')
                  .toList(growable: false);
              final history = all
                  .where((b) => b.status.toLowerCase() != 'reserved')
                  .toList(growable: false);

              return TabBarView(
                children: [
                  upcoming.isEmpty
                      ? EmptyStateView(
                          icon: Icons.calendar_today_outlined,
                          title: 'No upcoming bookings',
                          subtitle:
                              'Reserve a charging slot from any station to see it here.',
                          actionLabel: 'Find Station',
                          onAction: () => context.push('/stations'),
                        )
                      : ListView(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          children: [
                            ...upcoming.map(
                              (b) => BookingCard(
                                title: b.stationName,
                                subtitle:
                                    '${_formatDateTime(b.scheduledAt)} · LKR ${b.amountLkr.toStringAsFixed(0)}',
                                statusLabel: b.status,
                                onTap: () => _proceedToPayment(context, b),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            FilledButton.icon(
                              onPressed: () =>
                                  _proceedToPayment(context, upcoming.first),
                              icon: const Icon(Icons.payment),
                              label: const Text('Proceed to Payment'),
                            ),
                          ],
                        ),
                  history.isEmpty
                      ? const EmptyStateView(
                          icon: Icons.history_rounded,
                          title: 'No past bookings',
                          subtitle:
                              'Completed or cancelled bookings appear here.',
                        )
                      : ListView(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          children: history
                              .map(
                                (b) => BookingCard(
                                  title: b.stationName,
                                  subtitle: b.energyKwh != null
                                      ? '${b.energyKwh!.toStringAsFixed(1)} kWh delivered · LKR ${b.amountLkr.toStringAsFixed(0)}'
                                      : '${_formatDateTime(b.scheduledAt)} · LKR ${b.amountLkr.toStringAsFixed(0)}',
                                  statusLabel: b.status,
                                ),
                              )
                              .toList(growable: false),
                        ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
