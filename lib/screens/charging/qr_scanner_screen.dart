import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/data_availability.dart';
import '../../core/theme/app_tokens.dart';
import '../../widgets/data_availability_badge.dart';
import '../../widgets/nexvolt_ui.dart';
import '../../widgets/shad_feedback.dart';

enum _ScannerPermissionState { granted, denied, unsupported }

class _ParsedChargerQr {
  const _ParsedChargerQr({
    required this.chargerId,
    required this.stationName,
  });

  final String chargerId;
  final String stationName;
}

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final TextEditingController _codeController = TextEditingController();
  late _ScannerPermissionState _permissionState;
  String? _errorMessage;

  static final RegExp _nvCodePattern = RegExp(r'^NV-[A-Z0-9]{3,16}$');
  static final RegExp _prefixedPattern = RegExp(
    r'^(?:station|charger):([A-Za-z0-9_-]{3,32})$',
    caseSensitive: false,
  );

  bool get _isUnsupportedPlatform {
    if (kIsWeb) return true;
    return switch (defaultTargetPlatform) {
      TargetPlatform.windows ||
      TargetPlatform.linux ||
      TargetPlatform.macOS => true,
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.fuchsia => false,
    };
  }

  @override
  void initState() {
    super.initState();
    _permissionState = _isUnsupportedPlatform
        ? _ScannerPermissionState.unsupported
        : _ScannerPermissionState.granted;
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  _ParsedChargerQr? _parseQrPayload(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final upper = trimmed.toUpperCase();
    if (_nvCodePattern.hasMatch(upper)) {
      return _ParsedChargerQr(
        chargerId: upper,
        stationName: 'NexVolt Hub ($upper)',
      );
    }

    final prefixedMatch = _prefixedPattern.firstMatch(trimmed);
    if (prefixedMatch != null) {
      final id = prefixedMatch.group(1)!;
      return _ParsedChargerQr(
        chargerId: id,
        stationName: 'NexVolt Station $id',
      );
    }

    final uri = Uri.tryParse(trimmed);
    if (uri != null &&
        uri.scheme.toLowerCase() == 'nexvolt' &&
        (uri.host.toLowerCase() == 'charge' ||
            uri.host.toLowerCase() == 'station')) {
      final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      if (segments.isNotEmpty) {
        final id = segments.first;
        if (RegExp(r'^[A-Za-z0-9_-]{3,32}$').hasMatch(id)) {
          final stationName = uri.queryParameters['name']?.trim();
          return _ParsedChargerQr(
            chargerId: id,
            stationName: (stationName != null && stationName.isNotEmpty)
                ? stationName
                : 'NexVolt Station $id',
          );
        }
      }
    }

    return null;
  }

  void _handleQrSubmit(String payload) {
    final parsed = _parseQrPayload(payload);
    if (parsed == null) {
      const msg =
          'Invalid QR code. Scan or enter a valid NexVolt charger code '
          '(e.g. NV-1042 or nexvolt://charge/station-1).';
      setState(() => _errorMessage = msg);
      ShadToast.show(
        context,
        title: 'Invalid QR Code',
        description: msg,
        variant: ShadVariant.destructive,
      );
      return;
    }

    setState(() => _errorMessage = null);
    context.push(
      '/charging',
      extra: <String, dynamic>{
        'stationName': parsed.stationName,
        'chargerId': parsed.chargerId,
      },
    );
  }

  void _simulatePermissionDenied() {
    setState(() {
      _permissionState = _ScannerPermissionState.denied;
      _errorMessage = null;
    });
    ShadToast.show(
      context,
      title: 'Camera Permission Denied',
      description:
          'Allow camera access in your device settings or enter the charger code manually.',
      variant: ShadVariant.warning,
    );
  }

  void _retryPermission() {
    if (_isUnsupportedPlatform) {
      setState(() {
        _permissionState = _ScannerPermissionState.unsupported;
      });
      ShadToast.show(
        context,
        title: 'Camera Unavailable',
        description:
            'Live camera QR scanning is not supported on this platform. Use manual code entry.',
        variant: ShadVariant.info,
      );
      return;
    }
    setState(() {
      _permissionState = _ScannerPermissionState.granted;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDenied = _permissionState == _ScannerPermissionState.denied;
    final isUnsupported =
        _permissionState == _ScannerPermissionState.unsupported;

    return Scaffold(
      appBar: AppBar(title: const Text('QR Scanner')),
      body: ResponsiveContentContainer(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            GlassCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: SizedBox(
                height: 220,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isDenied
                          ? Icons.no_photography_outlined
                          : isUnsupported
                              ? Icons.desktop_access_disabled_rounded
                              : Icons.qr_code_scanner_rounded,
                      size: 64,
                      color: isDenied || isUnsupported
                          ? AppColors.warning
                          : AppColors.primary,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      isDenied
                          ? 'Camera permission denied'
                          : isUnsupported
                              ? 'Camera QR scanning unsupported on this platform'
                              : 'Align the station QR code inside the frame',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      isDenied
                          ? 'Enable camera permission in Settings to scan charger QR codes, or enter the charger code below.'
                          : isUnsupported
                              ? 'Enter the charger ID printed on the station below to start your session.'
                              : 'Camera hardware is simulated in this build; use a valid NexVolt code below or run a demo scan.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                    if (isDenied) ...[
                      const SizedBox(height: AppSpacing.md),
                      OutlinedButton.icon(
                        onPressed: _retryPermission,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Retry Camera Permission'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const Center(
              child: DataAvailabilityBadge(
                state: DataAvailabilityState.demo,
                detail: 'Camera QR hardware is simulated in this build',
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _codeController,
              textInputAction: TextInputAction.done,
              onSubmitted: _handleQrSubmit,
              decoration: InputDecoration(
                labelText: 'Charger Code or QR Payload',
                hintText: 'e.g. NV-1042 or nexvolt://charge/station-1',
                errorText: _errorMessage,
                prefixIcon: const Icon(Icons.qr_code_2_rounded),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            PrimaryGlowButton(
              label: 'Start Charging with Code',
              icon: Icons.bolt_rounded,
              onPressed: () => _handleQrSubmit(_codeController.text),
            ),
            const SizedBox(height: AppSpacing.sm),
            SecondaryGlassButton(
              label: 'Simulate Valid QR Scan (NV-1042)',
              icon: Icons.qr_code_scanner_rounded,
              onPressed: isDenied
                  ? null
                  : () => _handleQrSubmit('NV-1042'),
            ),
            if (!isDenied && !isUnsupported) ...[
              const SizedBox(height: AppSpacing.xs),
              TextButton(
                onPressed: _simulatePermissionDenied,
                child: const Text('Test Camera Permission Denied'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
