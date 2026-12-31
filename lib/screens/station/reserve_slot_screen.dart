import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/firestore_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/station_model.dart';
import '../../widgets/charger_type_chip.dart';
import '../../widgets/nexvolt_ui.dart';
import '../../widgets/shad_feedback.dart';

class ReserveSlotScreen extends StatefulWidget {
  const ReserveSlotScreen({
    super.key,
    this.repository,
    this.station,
    this.stationId,
    this.stationName,
    this.initialChargerType,
    this.amountLkr,
  });

  final AppRepository? repository;
  final StationModel? station;
  final String? stationId;
  final String? stationName;
  final String? initialChargerType;
  final double? amountLkr;

  @override
  State<ReserveSlotScreen> createState() => _ReserveSlotScreenState();
}

class _ReserveSlotScreenState extends State<ReserveSlotScreen> {
  static const List<String> _chargerTypes = ['CCS2', 'CHAdeMO', 'Type 2'];
  static const double _defaultAmountLkr = 350;

  late String _selectedChargerType;
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 9, minute: 0);
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialChargerType;
    _selectedChargerType = initial != null && _chargerTypes.contains(initial)
        ? initial
        : _chargerTypes.first;
  }

  String get _effectiveStationName =>
      widget.station?.name ?? widget.stationName ?? 'NexVolt Charging Hub';

  double get _effectiveAmountLkr => widget.amountLkr ?? _defaultAmountLkr;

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
    if (_saving) return;
    setState(() => _saving = true);

    final scheduled = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    try {
      await widget.repository?.createBooking(
        stationName: _effectiveStationName,
        scheduledAt: scheduled,
        amountLkr: _effectiveAmountLkr,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ShadToast.show(
        context,
        title: e.toString().replaceFirst('Exception: ', ''),
        variant: ShadVariant.warning,
      );
      return;
    }

    if (!mounted) return;
    setState(() => _saving = false);
    context.push(
      '/booking',
      extra: <String, dynamic>{
        'station': widget.station,
        'stationId': widget.stationId ?? widget.station?.id,
        'stationName': _effectiveStationName,
        'scheduledAt': scheduled,
        'chargerType': _selectedChargerType,
        'amountLkr': _effectiveAmountLkr,
      },
    );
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
                    title: Text(_effectiveStationName),
                    subtitle: Text(
                      'Reservation fee: LKR ${_effectiveAmountLkr.toStringAsFixed(0)}',
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.calendar_today),
                    title: Text('Date: $dateLabel'),
                    trailing: TextButton(
                      onPressed: _saving ? null : _pickDate,
                      child: const Text('Change'),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.access_time),
                    title: Text('Time: ${_selectedTime.format(context)}'),
                    trailing: TextButton(
                      onPressed: _saving ? null : _pickTime,
                      child: const Text('Change'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Connector Type',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: _chargerTypes
                        .map(
                          (type) => ChargerTypeChip(
                            type: type,
                            isSelected: _selectedChargerType == type,
                            onTap: _saving
                                ? null
                                : () => setState(
                                    () => _selectedChargerType = type,
                                  ),
                          ),
                        )
                        .toList(),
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
