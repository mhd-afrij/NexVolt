import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Legacy payment method model used by [PaymentScreen].
class PaymentMethod {
  final String id;
  final String type;
  final String lastDigits;
  bool isSelected;
  final IconData icon;
  final Color color;
  final String cvv;

  PaymentMethod({
    required this.id,
    required this.type,
    required this.lastDigits,
    this.isSelected = false,
    required this.icon,
    required this.color,
    required this.cvv,
  });

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'lastDigits': lastDigits,
      'isSelected': isSelected,
      'icon': icon.codePoint,
      'color': color.value,
      'cvv': cvv,
    };
  }

  factory PaymentMethod.fromMap(Map<String, dynamic> map, {String id = ''}) {
    return PaymentMethod(
      id: id,
      type: map['type'] ?? 'Card',
      lastDigits: map['lastDigits'] ?? '',
      isSelected: map['isSelected'] ?? false,
      icon: _iconFromCodePoint(map['icon'] as int?),
      color: Color(map['color'] as int? ?? Colors.blue.value),
      cvv: map['cvv'] ?? '',
    );
  }

  static IconData _iconFromCodePoint(int? codePoint) {
    if (codePoint == Icons.account_balance_wallet.codePoint) {
      return Icons.account_balance_wallet;
    }
    if (codePoint == Icons.payments.codePoint) {
      return Icons.payments;
    }
    return Icons.credit_card;
  }

  factory PaymentMethod.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PaymentMethod(
      id: doc.id,
      type: data['type'] ?? 'Card',
      lastDigits: data['lastDigits'] ?? '',
      isSelected: false,
      icon: Icons.credit_card,
      color: Colors.blue,
      cvv: data['cvv'] ?? '',
    );
  }
}

/// Safe persisted payment method model stored under `users/{uid}/paymentMethods`.
///
/// Never stores full card numbers (13-19 digits) or CVV/security codes.
class PaymentMethodModel {
  const PaymentMethodModel({
    required this.id,
    required this.label,
    required this.brand,
    required this.holderName,
    required this.last4,
    required this.expiry,
    this.isDefault = false,
    this.createdAt,
  });

  final String id;
  final String label;
  final String brand;
  final String holderName;
  final String last4;
  final String expiry;
  final bool isDefault;
  final DateTime? createdAt;

  static final RegExp _fullCardNumberPattern = RegExp(
    r'(?<!\d)(?:\d[ -]*?){13,19}(?!\d)',
  );

  static const Set<String> _forbiddenKeys = {
    'cvv',
    'cvc',
    'cvn',
    'securitycode',
    'cardnumber',
    'fullcardnumber',
    'pan',
  };

  /// Returns `true` if [value] contains anything resembling a 13-19 digit card number.
  static bool containsFullCardNumber(String value) {
    if (value.isEmpty) return false;
    return _fullCardNumberPattern.hasMatch(value);
  }

  /// Validates that [method] contains no full card number (13-19 digits) or
  /// over-long digit sequences in [last4]. Throws [ArgumentError] if unsafe.
  static void validateSafe(PaymentMethodModel method) {
    final fields = <String, String>{
      'label': method.label,
      'brand': method.brand,
      'holderName': method.holderName,
      'last4': method.last4,
      'expiry': method.expiry,
    };
    for (final entry in fields.entries) {
      if (containsFullCardNumber(entry.value)) {
        throw ArgumentError.value(
          entry.value,
          entry.key,
          'Full card numbers (13-19 digits) are not permitted.',
        );
      }
    }
    final digitsOnly = method.last4.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length > 4) {
      throw ArgumentError.value(
        method.last4,
        'last4',
        'Only the last 4 digits may be stored.',
      );
    }
  }

  /// Strips forbidden keys (CVV/PAN/cardNumber) and redacts any 13-19 digit
  /// sequences from string values in [raw].
  static Map<String, dynamic> stripSensitiveFields(Map<String, dynamic> raw) {
    final sanitized = <String, dynamic>{};
    for (final entry in raw.entries) {
      if (_forbiddenKeys.contains(entry.key.toLowerCase())) {
        continue;
      }
      final val = entry.value;
      if (val is String) {
        sanitized[entry.key] = val.replaceAll(_fullCardNumberPattern, '****');
      } else {
        sanitized[entry.key] = val;
      }
    }
    return sanitized;
  }

  static String _sanitizeLast4(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length <= 4) return digits;
    return digits.substring(digits.length - 4);
  }

  PaymentMethodModel copyWith({
    String? id,
    String? label,
    String? brand,
    String? holderName,
    String? last4,
    String? expiry,
    bool? isDefault,
    DateTime? createdAt,
  }) {
    return PaymentMethodModel(
      id: id ?? this.id,
      label: label ?? this.label,
      brand: brand ?? this.brand,
      holderName: holderName ?? this.holderName,
      last4: last4 ?? this.last4,
      expiry: expiry ?? this.expiry,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory PaymentMethodModel.fromMap(
    Map<String, dynamic> map, {
    String id = '',
  }) {
    final clean = stripSensitiveFields(map);
    final rawLast4 =
        (clean['last4'] as String?) ?? (clean['lastDigits'] as String?) ?? '';
    final createdAtRaw = clean['createdAt'];
    DateTime? parsedCreatedAt;
    if (createdAtRaw is Timestamp) {
      parsedCreatedAt = createdAtRaw.toDate();
    } else if (createdAtRaw is DateTime) {
      parsedCreatedAt = createdAtRaw;
    } else if (createdAtRaw is String) {
      parsedCreatedAt = DateTime.tryParse(createdAtRaw);
    }

    return PaymentMethodModel(
      id: id.isNotEmpty ? id : (clean['id'] as String? ?? ''),
      label: clean['label'] as String? ?? '',
      brand:
          (clean['brand'] as String?) ?? (clean['type'] as String?) ?? 'Card',
      holderName: clean['holderName'] as String? ?? '',
      last4: _sanitizeLast4(rawLast4),
      expiry: clean['expiry'] as String? ?? '',
      isDefault: clean['isDefault'] as bool? ?? false,
      createdAt: parsedCreatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    final cleanLabel = label.replaceAll(_fullCardNumberPattern, '****');
    final cleanHolder = holderName.replaceAll(_fullCardNumberPattern, '****');
    final cleanBrand = brand.replaceAll(_fullCardNumberPattern, '****');
    return {
      'id': id,
      'label': cleanLabel,
      'brand': cleanBrand,
      'holderName': cleanHolder,
      'last4': _sanitizeLast4(last4),
      'expiry': expiry.replaceAll(_fullCardNumberPattern, '****'),
      'isDefault': isDefault,
      if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
    };
  }
}
