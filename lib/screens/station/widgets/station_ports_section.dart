import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../models/station_model.dart';

class StationPortData {
  const StationPortData({
    required this.type,
    required this.availability,
    required this.price,
    required this.powerKw,
  });

  final String type;
  final StationAvailabilityStatus availability;
  final String price;
  final int powerKw;
}

class StationPortCard extends StatelessWidget {
  const StationPortCard({
    super.key,
    required this.port,
    required this.isSelected,
    required this.onTap,
  });

  final StationPortData port;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = port.availability.color;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected
                    ? AppColors.primary
                    : AppColors.cardBackgroundElevated,
                width: isSelected ? 1.5 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        blurRadius: 18,
                        spreadRadius: -4,
                      ),
                    ]
                  : const [],
            ),
            child: Row(
              children: [
                Icon(
                  Icons.bolt,
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.textPrimary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${port.type} · ${port.powerKw} kW',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        port.availability.label,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  port.price,
                  style: TextStyle(
                    color: port.availability ==
                            StationAvailabilityStatus.available
                        ? AppColors.primary
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
