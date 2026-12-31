import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/data_availability.dart';
import '../../widgets/data_availability_badge.dart';

class QrScannerScreen extends StatelessWidget {
  const QrScannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('QR Scanner')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.black26),
                ),
                child: const Center(
                  child: Icon(Icons.qr_code_scanner, size: 90),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const DataAvailabilityBadge(
              state: DataAvailabilityState.demo,
              detail: 'Camera QR hardware is simulated in this build',
            ),
            const SizedBox(height: 8),
            const Text('Align the station QR code inside the frame.'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => context.push('/charging'),
              child: const Text('Simulate QR Scan'),
            ),
          ],
        ),
      ),
    );
  }
}
