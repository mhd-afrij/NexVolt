import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/firestore_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/booking_model.dart';
import '../../widgets/booking_card.dart';
import '../../widgets/nexvolt_ui.dart';

class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({super.key, this.repository});

  final AppRepository? repository;

  @override
  State<BookingHistoryScreen> createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen> {
  String _statusFilter = 'all';

  String _formatDateTime(DateTime d) {
    final date =
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final time =
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return '$date $time';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Booking History')),
      body: ResponsiveContentContainer(
        child: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  for (final entry in const [
                    ('all', 'All'),
                    ('reserved', 'Reserved'),
                    ('completed', 'Completed'),
                    ('cancelled', 'Cancelled'),
                  ]) ...[
                    FilterChip(
                      label: Text(entry.$2),
                      selected: _statusFilter == entry.$1,
                      onSelected: (_) =>
                          setState(() => _statusFilter = entry.$1),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<BookingModel>>(
                stream: widget.repository?.watchBookings() ??
                    Stream<List<BookingModel>>.value(const []),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const EmptyStateView(
                      icon: Icons.cloud_off_rounded,
                      title: 'Unable to load booking history',
                      subtitle: 'Check your connection and try again.',
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final allBookings = snapshot.data ?? const <BookingModel>[];
                  if (allBookings.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.receipt_long_outlined,
                      title: 'No bookings yet',
                      subtitle:
                          'Your slot reservations and receipts will appear here.',
                      actionLabel: 'Browse Stations',
                      onAction: () => context.push('/stations'),
                    );
                  }

                  final bookings = _statusFilter == 'all'
                      ? allBookings
                      : allBookings
                          .where(
                            (b) => b.status.toLowerCase() == _statusFilter,
                          )
                          .toList(growable: false);

                  if (bookings.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.filter_list_off_rounded,
                      title: 'No $_statusFilter bookings',
                      subtitle: 'Select another filter to view your bookings.',
                      actionLabel: 'Show All',
                      onAction: () => setState(() => _statusFilter = 'all'),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: bookings.length,
                    itemBuilder: (context, index) {
                      final b = bookings[index];
                      final energyPart = b.energyKwh != null
                          ? ' · ${b.energyKwh!.toStringAsFixed(1)} kWh'
                          : '';
                      return BookingCard(
                        title: b.stationName,
                        subtitle:
                            '${_formatDateTime(b.scheduledAt)} · LKR ${b.amountLkr.toStringAsFixed(0)}$energyPart',
                        statusLabel: b.status,
                        onTap: b.status.toLowerCase() == 'reserved'
                            ? () => context.push(
                                  '/payment',
                                  extra: <String, dynamic>{
                                    'bookingId': b.id,
                                    'stationName': b.stationName,
                                    'scheduledAt': b.scheduledAt,
                                    'amountLkr': b.amountLkr,
                                  },
                                )
                            : null,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
