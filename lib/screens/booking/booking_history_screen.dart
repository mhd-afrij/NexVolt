import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/firestore_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/booking_model.dart';
import '../../widgets/booking_card.dart';
import '../../widgets/nexvolt_ui.dart';

class BookingHistoryScreen extends StatelessWidget {
  const BookingHistoryScreen({super.key, this.repository});

  final AppRepository? repository;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Booking History')),
      body: ResponsiveContentContainer(
        child: StreamBuilder<List<BookingModel>>(
          stream:
              repository?.watchBookings() ??
              Stream<List<BookingModel>>.value(const []),
          builder: (context, snapshot) {
            final bookings = snapshot.data ?? const <BookingModel>[];
            if (bookings.isEmpty) {
              return EmptyStateView(
                icon: Icons.receipt_long_outlined,
                title: 'No bookings yet',
                subtitle:
                    'Your slot reservations and receipts will appear here.',
                actionLabel: 'Browse Stations',
                onAction: () => context.push('/stations'),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: bookings.length,
              itemBuilder: (context, index) {
                final b = bookings[index];
                final d = b.scheduledAt;
                final dateStr =
                    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
                return BookingCard(
                  title: b.stationName,
                  subtitle: '$dateStr · LKR ${b.amountLkr.toStringAsFixed(0)}',
                  statusLabel: b.status,
                  onTap: () => context.push('/stations'),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
