import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/firestore_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../widgets/nexvolt_ui.dart';

class ReserveSlotScreen extends StatefulWidget {
  const ReserveSlotScreen({
    super.key,
    this.repository,
    this.stationName = 'NexVolt Charging Hub',
  });

  final AppRepository? repository;
  final String stationName;

  @override
  State<ReserveSlotScreen> createState() => _ReserveSlotScreenState();
}

class _ReserveSlotScreenState extends State<ReserveSlotScreen> {
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 9, minute: 0);
  bool _saving = false;

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (date != null) {
      setState(() => _selectedDate = date);
    }
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (time != null) {
      setState(() => _selectedTime = time);
    }
  }

  Future<void> _confirm() async {
    setState(() => _saving = true);
    final scheduled = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
    await widget.repository?.createBooking(
      stationName: widget.stationName,
      scheduledAt: scheduled,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    context.push('/booking');
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel =
        '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';

    return Scaffold(
      appBar: AppBar(title: const Text('Reserve Slot')),
      body: ResponsiveContentContainer(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.ev_station_rounded),
                    title: Text(widget.stationName),
                    subtitle: const Text('Estimated slot fee: LKR 350'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.calendar_today),
                    title: Text('Date: $dateLabel'),
                    trailing: TextButton(
                      onPressed: _pickDate,
                      child: const Text('Change'),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.access_time),
                    title: Text('Time: ${_selectedTime.format(context)}'),
                    trailing: TextButton(
                      onPressed: _pickTime,
                      child: const Text('Change'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const AppCard(
              child: Text(
                'Charging is billed separately by kWh delivered at the station.',
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _saving ? null : _confirm,
              child: Text(_saving ? 'Reserving...' : 'Confirm Reservation'),
            ),
          ],
        ),
      ),
    );
  }
}
