import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/data_availability.dart';
import '../../core/services/firestore_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/payment_method_model.dart';
import '../../widgets/data_availability_badge.dart';
import '../../widgets/nexvolt_ui.dart';
import '../../widgets/payment_method_tile.dart';
import '../../widgets/shad_feedback.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({
    super.key,
    this.repository,
    this.bookingExtra,
  });

  final AppRepository? repository;
  final Map<String, dynamic>? bookingExtra;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  static const String _stationPayId = '__pay_at_station__';

  String? _selectedMethodId;
  bool _submitting = false;

  String get _stationName =>
      widget.bookingExtra?['stationName'] as String? ?? 'NexVolt Charging Hub';

  double get _amountLkr =>
      (widget.bookingExtra?['amountLkr'] as num?)?.toDouble() ?? 350.0;

  DateTime? get _scheduledAt =>
      widget.bookingExtra?['scheduledAt'] as DateTime?;

  String? get _chargerType =>
      widget.bookingExtra?['chargerType'] as String?;

  String _formatDateTime(DateTime dt) {
    final y = dt.year;
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  IconData _brandIcon(String brand) {
    switch (brand.toLowerCase()) {
      case 'wallet':
        return Icons.account_balance_wallet_rounded;
      case 'cash':
        return Icons.payments_rounded;
      default:
        return Icons.credit_card_rounded;
    }
  }

  Future<void> _showAddMethodDialog() async {
    final labelController = TextEditingController();
    final holderController = TextEditingController();
    final last4Controller = TextEditingController();
    final expiryController = TextEditingController();
    String selectedBrand = 'Visa';
    final formKey = GlobalKey<FormState>();
    bool saving = false;

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (dialogContext, setDialogState) {
              return AlertDialog(
                title: const Text('Add Payment Method'),
                content: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: labelController,
                          decoration: const InputDecoration(
                            labelText: 'Label',
                            hintText: 'Personal Visa',
                          ),
                          textCapitalization: TextCapitalization.words,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Enter a label';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        DropdownButtonFormField<String>(
                          initialValue: selectedBrand,
                          decoration: const InputDecoration(labelText: 'Brand'),
                          items: const [
                            DropdownMenuItem(value: 'Visa', child: Text('Visa')),
                            DropdownMenuItem(
                              value: 'Mastercard',
                              child: Text('Mastercard'),
                            ),
                            DropdownMenuItem(value: 'Amex', child: Text('Amex')),
                            DropdownMenuItem(
                              value: 'Wallet',
                              child: Text('Mobile Wallet'),
                            ),
                          ],
                          onChanged: saving
                              ? null
                              : (val) {
                                  if (val != null) {
                                    setDialogState(() => selectedBrand = val);
                                  }
                                },
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextFormField(
                          controller: holderController,
                          decoration: const InputDecoration(
                            labelText: 'Cardholder Name',
                          ),
                          textCapitalization: TextCapitalization.words,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Enter holder name';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextFormField(
                          controller: last4Controller,
                          decoration: const InputDecoration(
                            labelText: 'Last 4 digits only',
                            hintText: '4242',
                          ),
                          keyboardType: TextInputType.number,
                          maxLength: 4,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          validator: (v) {
                            final digits = (v ?? '').trim();
                            if (!RegExp(r'^\d{4}$').hasMatch(digits)) {
                              return 'Enter exactly 4 digits';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextFormField(
                          controller: expiryController,
                          decoration: const InputDecoration(
                            labelText: 'Expiry (MM/YY)',
                            hintText: '08/28',
                          ),
                          keyboardType: TextInputType.datetime,
                          maxLength: 5,
                          validator: (v) {
                            final exp = (v ?? '').trim();
                            if (!RegExp(r'^(0[1-9]|1[0-2])\/\d{2}$')
                                .hasMatch(exp)) {
                              return 'Use MM/YY format';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed:
                        saving ? null : () => Navigator.of(dialogContext).pop(),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (!(formKey.currentState?.validate() ?? false)) {
                              return;
                            }
                            setDialogState(() => saving = true);
                            final method = PaymentMethodModel(
                              id: '',
                              label: labelController.text.trim(),
                              brand: selectedBrand,
                              holderName: holderController.text.trim(),
                              last4: last4Controller.text.trim(),
                              expiry: expiryController.text.trim(),
                            );
                            try {
                              await widget.repository?.addPaymentMethod(method);
                              if (!dialogContext.mounted) return;
                              Navigator.of(dialogContext).pop();
                              if (mounted) {
                                ShadToast.show(
                                  context,
                                  title: 'Payment method saved.',
                                  variant: ShadVariant.success,
                                );
                              }
                            } catch (e) {
                              setDialogState(() => saving = false);
                              if (mounted) {
                                ShadToast.show(
                                  context,
                                  title: 'Could not save payment method.',
                                  variant: ShadVariant.destructive,
                                );
                              }
                            }
                          },
                    child: Text(saving ? 'Saving...' : 'Save'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      labelController.dispose();
      holderController.dispose();
      last4Controller.dispose();
      expiryController.dispose();
    }
  }

  Future<void> _removeMethod(PaymentMethodModel method) async {
    try {
      await widget.repository?.removePaymentMethod(method.id);
      if (!mounted) return;
      if (_selectedMethodId == method.id) {
        setState(() => _selectedMethodId = null);
      }
      ShadToast.show(
        context,
        title: 'Removed ${method.label}.',
        variant: ShadVariant.success,
      );
    } catch (_) {
      if (!mounted) return;
      ShadToast.show(
        context,
        title: 'Unable to remove payment method.',
        variant: ShadVariant.destructive,
      );
    }
  }

  Future<void> _confirmPayment(List<PaymentMethodModel> savedMethods) async {
    if (_submitting) return;
    setState(() => _submitting = true);

    String paymentLabel = 'Pay at Station';
    if (_selectedMethodId != null && _selectedMethodId != _stationPayId) {
      for (final m in savedMethods) {
        if (m.id == _selectedMethodId) {
          paymentLabel = '${m.label} (${m.brand} •••• ${m.last4})';
          break;
        }
      }
    }

    if (!mounted) return;
    setState(() => _submitting = false);
    context.push(
      '/booking-success',
      extra: <String, dynamic>{
        'bookingId': widget.bookingExtra?['bookingId'],
        'stationName': _stationName,
        'scheduledAt': _scheduledAt,
        'amountLkr': _amountLkr,
        'chargerType': _chargerType,
        'paymentMethodLabel': paymentLabel,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment'),
        actions: [
          if (widget.repository != null)
            IconButton(
              tooltip: 'Add Payment Method',
              onPressed: _submitting ? null : _showAddMethodDialog,
              icon: const Icon(Icons.add_card_rounded),
            ),
        ],
      ),
      body: ResponsiveContentContainer(
        child: StreamBuilder<List<PaymentMethodModel>>(
          stream: widget.repository?.watchPaymentMethods() ??
              Stream<List<PaymentMethodModel>>.value(const []),
          builder: (context, snapshot) {
            final savedMethods = snapshot.data ?? const <PaymentMethodModel>[];
            final effectiveSelected = _selectedMethodId ??
                (savedMethods.isNotEmpty
                    ? savedMethods.first.id
                    : _stationPayId);

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Reservation Summary',
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            'LKR ${_amountLkr.toStringAsFixed(0)}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        _stationName,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (_scheduledAt != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Slot: ${_formatDateTime(_scheduledAt!)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                      if (_chargerType != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Connector: $_chargerType',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      const DataAvailabilityBadge(
                        state: DataAvailabilityState.demo,
                        detail:
                            'Card authorization is simulated; only masked metadata is stored',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Saved Payment Methods',
                      style: theme.textTheme.titleSmall,
                    ),
                    if (widget.repository != null)
                      TextButton.icon(
                        onPressed: _submitting ? null : _showAddMethodDialog,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add Card'),
                      ),
                  ],
                ),
                if (savedMethods.isEmpty)
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'No saved payment methods yet',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Add a card label and last 4 digits, or pay at the station.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  )
                else
                  ...savedMethods.map(
                    (method) => PaymentMethodTile(
                      method: method.brand.toLowerCase(),
                      label: '${method.label} · •••• ${method.last4}',
                      subtitle:
                          '${method.brand} · ${method.holderName} · Exp ${method.expiry}',
                      icon: _brandIcon(method.brand),
                      isSelected: effectiveSelected == method.id,
                      onTap: () =>
                          setState(() => _selectedMethodId = method.id),
                      onDelete: widget.repository == null || _submitting
                          ? null
                          : () => _removeMethod(method),
                    ),
                  ),
                PaymentMethodTile(
                  method: 'station',
                  label: 'Pay at Station',
                  subtitle: 'Settle reservation fee at the charging hub',
                  icon: Icons.payments_rounded,
                  isSelected: effectiveSelected == _stationPayId,
                  onTap: () =>
                      setState(() => _selectedMethodId = _stationPayId),
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: _submitting
                      ? null
                      : () {
                          _selectedMethodId ??= effectiveSelected;
                          _confirmPayment(savedMethods);
                        },
                  child: Text(
                    _submitting ? 'Confirming...' : 'Confirm Payment',
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
