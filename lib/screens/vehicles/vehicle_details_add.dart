import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/local_auth_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/text_styles.dart';
import '../../widgets/glass_components.dart';
import '../../widgets/shad_feedback.dart';

class VehicleDetailsAddScreen extends StatefulWidget {
  final String userId;
  final AppRepository? repository;

  const VehicleDetailsAddScreen({
    super.key,
    required this.userId,
    this.repository,
  });

  @override
  State<VehicleDetailsAddScreen> createState() => _VehicleDetailsScreenState();
}

class _VehicleDetailsScreenState extends State<VehicleDetailsAddScreen> {
  int _currentStep = 0;

  String? selectedVehicle, vehicleType, batteryVoltage, connectorType;

  final PageController _pageController = PageController();

  final List<Map<String, String>> vehicleSpecs = const [
    {
      'vehicle': 'Tesla Model 3',
      'type': 'Car',
      'battery_voltage': '350-400V',
      'connector': 'Type 2 / CCS',
      'image': 'assets/vehicles/ev_sedan.jpg',
    },
    {
      'vehicle': 'Nissan Leaf',
      'type': 'Car',
      'battery_voltage': '350V',
      'connector': 'CHAdeMO',
      'image': 'assets/vehicles/ev_hatchback.jpg',
    },
    {
      'vehicle': 'Hyundai Kona Electric',
      'type': 'Car',
      'battery_voltage': '356V',
      'connector': 'Type 2 / CCS',
      'image': 'assets/vehicles/ev_hatchback.jpg',
    },
    {
      'vehicle': 'MG ZS EV',
      'type': 'Car',
      'battery_voltage': '350V',
      'connector': 'Type 2 / CCS',
      'image': 'assets/vehicles/ev_suv.jpg',
    },
    {
      'vehicle': 'BYD Atto 3',
      'type': 'Car',
      'battery_voltage': '400V',
      'connector': 'Type 2 / CCS',
      'image': 'assets/vehicles/ev_suv.jpg',
    },
    {
      'vehicle': 'Tata Nexon EV',
      'type': 'Car',
      'battery_voltage': '300-400V',
      'connector': 'Type 2 / CCS',
      'image': 'assets/vehicles/ev_suv.jpg',
    },
    {
      'vehicle': 'Ather 450X',
      'type': 'Bike',
      'battery_voltage': '51V',
      'connector': 'Proprietary',
      'image': 'assets/vehicles/ev_scooter.jpg',
    },
    {
      'vehicle': 'Ola S1 Pro',
      'type': 'Bike',
      'battery_voltage': '48V',
      'connector': 'Proprietary',
      'image': 'assets/vehicles/ev_scooter.jpg',
    },
    {
      'vehicle': 'TVS iQube',
      'type': 'Bike',
      'battery_voltage': '48V',
      'connector': 'Portable Charger',
      'image': 'assets/vehicles/ev_scooter.jpg',
    },
  ];

  List<String> get vehicleTypes =>
      vehicleSpecs.map((spec) => spec['type']!).toSet().toList()..sort();

  List<Map<String, String>> get filteredSpecs {
    final specs = vehicleSpecs
        .where((spec) => vehicleType == null || spec['type'] == vehicleType)
        .toList();
    specs.sort((a, b) => a['vehicle']!.compareTo(b['vehicle']!));
    return specs;
  }

  List<String> get batteryVoltages {
    final values = vehicleSpecs
        .where((spec) => vehicleType == null || spec['type'] == vehicleType)
        .map((spec) => spec['battery_voltage']!)
        .toSet()
        .toList();
    values.sort();
    return values;
  }

  List<String> get connectorTypes {
    final values = vehicleSpecs
        .where((spec) => vehicleType == null || spec['type'] == vehicleType)
        .map((spec) => spec['connector']!)
        .toSet()
        .toList();
    values.sort();
    return values;
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectVehicle(Map<String, String> spec) {
    setState(() {
      selectedVehicle = spec['vehicle'];
      vehicleType = spec['type'];
      batteryVoltage = spec['battery_voltage'];
      connectorType = spec['connector'];
    });
  }

  void _selectVehicleType(String type) {
    setState(() {
      vehicleType = type;
      if (selectedVehicle != null) {
        final currentSpec = vehicleSpecs.where(
          (s) => s['vehicle'] == selectedVehicle && s['type'] == type,
        );
        if (currentSpec.isEmpty) {
          selectedVehicle = null;
        }
      }
      if (!batteryVoltages.contains(batteryVoltage)) {
        batteryVoltage = null;
      }
      if (!connectorTypes.contains(connectorType)) {
        connectorType = null;
      }
    });
  }

  void _previousStep() {
    if (_currentStep == 0) return;
    setState(() => _currentStep--);
    _pageController.previousPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void nextStep() {
    if (_currentStep == 0 && vehicleType == null) {
      ShadToast.show(
        context,
        title: 'Please select a vehicle type.',
        variant: ShadVariant.warning,
      );
      return;
    }

    if (_currentStep == 1 &&
        (batteryVoltage == null || connectorType == null)) {
      ShadToast.show(
        context,
        title: 'Please select battery voltage and connector type.',
        variant: ShadVariant.warning,
      );
      return;
    }

    if (_currentStep < 1) {
      setState(() => _currentStep++);
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } else {
      saveVehicle();
    }
  }

  Future<void> saveVehicle() async {
    final activeUserId = LocalAuthService.currentUserId ?? widget.userId;
    final modelName = selectedVehicle ?? 'Unknown Vehicle';
    final plate = vehicleType?.trim().isNotEmpty == true ? vehicleType! : '-';
    final ownsRepo = widget.repository == null;
    final repository = widget.repository ?? AppRepository(useRemoteDb: true);

    try {
      await repository.addVehicle(
        userId: activeUserId,
        model: modelName,
        plate: plate.isEmpty ? '-' : plate,
        batteryPercent: 0,
        vehicle: selectedVehicle,
        vehicleType: vehicleType,
        battery: batteryVoltage,
        connector: connectorType,
        batteryVoltage: batteryVoltage,
        connectorType: connectorType,
      );
      LocalAuthService.markHasVehicle(true);
    } catch (_) {
      if (!mounted) return;
      ShadToast.show(
        context,
        title: 'Failed to save vehicle.',
        variant: ShadVariant.destructive,
      );
      return;
    } finally {
      if (ownsRepo) {
        await repository.dispose();
      }
    }

    if (!mounted) return;

    ShadToast.show(
      context,
      title: 'Vehicle saved successfully!',
      variant: ShadVariant.success,
    );

    context.go('/home');
  }

  Widget _buildStepIndicator() {
    return Row(
      children: [
        Expanded(
          child: _StepSegment(
            active: _currentStep == 0,
            completed: _currentStep > 0,
            label: 'Vehicle & Type',
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _StepSegment(
            active: _currentStep == 1,
            completed: false,
            label: 'Power & Port',
          ),
        ),
      ],
    );
  }

  Widget _step1() {
    final specs = filteredSpecs;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Text(
          'Vehicle Type',
          style: AppTextStyles.h3(
            color: Theme.of(context).colorScheme.onSurface,
          ).copyWith(fontSize: 15),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: vehicleTypes.map((type) {
            final isSelected = vehicleType == type;
            final isCar = type == 'Car';
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: type == vehicleTypes.first ? AppSpacing.sm : 0,
                  left: type == vehicleTypes.last ? AppSpacing.sm / 2 : 0,
                ),
                child: _VisualTypeCard(
                  title: isCar ? 'Electric Car' : 'Electric Bike',
                  subtitle: isCar ? '4-wheel EV' : '2-wheel EV',
                  imageAsset: isCar
                      ? 'assets/vehicles/ev_sedan.jpg'
                      : 'assets/vehicles/ev_scooter.jpg',
                  fallbackIcon: isCar
                      ? Icons.directions_car_filled_rounded
                      : Icons.two_wheeler_rounded,
                  selected: isSelected,
                  onTap: () => _selectVehicleType(type),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Select Vehicle',
              style: AppTextStyles.h3(
                color: Theme.of(context).colorScheme.onSurface,
              ).copyWith(fontSize: 15),
            ),
            if (vehicleType != null)
              GestureDetector(
                onTap: () => setState(() {
                  vehicleType = null;
                  selectedVehicle = null;
                }),
                child: Text(
                  'Show all',
                  style: AppTextStyles.caption(color: AppColors.accent),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: specs.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: AppSpacing.sm + 2,
            crossAxisSpacing: AppSpacing.sm + 2,
            childAspectRatio: 1.04,
          ),
          itemBuilder: (context, index) {
            final spec = specs[index];
            final name = spec['vehicle']!;
            final isCar = spec['type'] == 'Car';
            final isSelected = selectedVehicle == name;
            return _VisualVehicleCard(
              name: name,
              voltage: spec['battery_voltage']!,
              connector: spec['connector']!,
              imageAsset: spec['image']!,
              fallbackIcon: isCar
                  ? Icons.electric_car_rounded
                  : Icons.electric_moped_rounded,
              selected: isSelected,
              onTap: () => _selectVehicle(spec),
            );
          },
        ),
      ],
    );
  }

  String get _selectedVehicleImageAsset {
    if (selectedVehicle != null) {
      final match = vehicleSpecs.where((s) => s['vehicle'] == selectedVehicle);
      if (match.isNotEmpty) return match.first['image']!;
    }
    return vehicleType == 'Bike'
        ? 'assets/vehicles/ev_scooter.jpg'
        : 'assets/vehicles/ev_sedan.jpg';
  }

  String _connectorImageAsset(String connector) {
    switch (connector) {
      case 'Type 2 / CCS':
        return 'assets/connectors/connector_ccs.jpg';
      case 'CHAdeMO':
        return 'assets/connectors/connector_chademo.jpg';
      case 'Proprietary':
      case 'Portable Charger':
      default:
        return 'assets/connectors/connector_portable.jpg';
    }
  }

  Widget _step2() {
    final isCar = vehicleType == 'Car';
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // Selected vehicle summary banner
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.elevated.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 60,
                  height: 44,
                  child: Image.asset(
                    _selectedVehicleImageAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: AppColors.primary.withValues(alpha: 0.14),
                      child: Icon(
                        isCar
                            ? Icons.electric_car_rounded
                            : Icons.electric_moped_rounded,
                        color: AppColors.primary,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedVehicle ?? (isCar ? 'Electric Car' : 'Electric Bike'),
                      style: AppTextStyles.h3(color: AppColors.white)
                          .copyWith(fontSize: 15),
                    ),
                    Text(
                      selectedVehicle != null
                          ? (isCar ? 'Electric Car' : 'Electric Bike')
                          : (isCar ? '4-wheel EV' : '2-wheel EV'),
                      style: AppTextStyles.caption(
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: _previousStep,
                child: Text(
                  'Change',
                  style: AppTextStyles.caption(color: AppColors.accent),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Battery Voltage',
          style: AppTextStyles.h3(color: AppColors.white).copyWith(fontSize: 15),
        ),
        const SizedBox(height: AppSpacing.sm),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: batteryVoltages.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 2.35,
          ),
          itemBuilder: (context, index) {
            final voltage = batteryVoltages[index];
            return _VisualSpecTile(
              label: voltage,
              icon: Icons.bolt_rounded,
              selected: batteryVoltage == voltage,
              onTap: () => setState(() => batteryVoltage = voltage),
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Connector Type',
          style: AppTextStyles.h3(
            color: Theme.of(context).colorScheme.onSurface,
          ).copyWith(fontSize: 15),
        ),
        const SizedBox(height: AppSpacing.sm),
        ...connectorTypes.map((connector) {
          final isSelected = connectorType == connector;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _VisualConnectorCard(
              name: connector,
              subtitle: _connectorSubtitle(connector),
              imageAsset: _connectorImageAsset(connector),
              selected: isSelected,
              onTap: () => setState(() => connectorType = connector),
            ),
          );
        }),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Icon(
                batteryVoltage != null && connectorType != null
                    ? Icons.verified_rounded
                    : Icons.tune_rounded,
                size: 16,
                color: batteryVoltage != null && connectorType != null
                    ? AppColors.primary
                    : AppColors.mutedText,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  batteryVoltage != null && connectorType != null
                      ? 'Ready: $batteryVoltage  $connectorType'
                      : 'Select both battery voltage and connector to continue',
                  style: AppTextStyles.caption(
                    color: batteryVoltage != null && connectorType != null
                        ? AppColors.secondaryText
                        : AppColors.mutedText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _connectorSubtitle(String connector) {
    switch (connector) {
      case 'Type 2 / CCS':
        return 'AC & DC high-speed charging';
      case 'CHAdeMO':
        return 'DC fast charging standard';
      case 'Proprietary':
        return 'Manufacturer dock connector';
      case 'Portable Charger':
        return 'Standard wall-socket adapter';
      default:
        return 'Compatible EV port';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (_currentStep > 0) ...[
                    GlowIconButton(
                      icon: Icons.arrow_back_rounded,
                      onPressed: _previousStep,
                    ),
                    const SizedBox(width: AppSpacing.md),
                  ],
                  Expanded(
                    child: Text(
                      'Vehicle Details',
                      style: AppTextStyles.h1(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Choose your EV model and charging connector.',
                style: AppTextStyles.body(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  size: 14,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _buildStepIndicator(),
              const SizedBox(height: AppSpacing.lg),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [_step1(), _step2()],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              PrimaryGlowButton(
                label: _currentStep < 1 ? 'Next' : 'Save Vehicle',
                onPressed: nextStep,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepSegment extends StatelessWidget {
  const _StepSegment({
    required this.active,
    required this.completed,
    required this.label,
  });

  final bool active;
  final bool completed;
  final String label;

  @override
  Widget build(BuildContext context) {
    final barColor = active
        ? AppColors.primary
        : completed
            ? AppColors.accent.withValues(alpha: 0.45)
            : AppColors.border;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 3,
          decoration: BoxDecoration(
            color: barColor,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            if (completed) ...[
              const Icon(
                Icons.check_rounded,
                size: 13,
                color: AppColors.accent,
              ),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption(
                  color: active
                      ? Theme.of(context).colorScheme.onSurface
                      : completed
                          ? Theme.of(context).colorScheme.onSurfaceVariant
                          : AppColors.mutedText,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _VisualTypeCard extends StatelessWidget {
  const _VisualTypeCard({
    required this.title,
    required this.subtitle,
    required this.imageAsset,
    required this.fallbackIcon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String imageAsset;
  final IconData fallbackIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(AppSpacing.sm + 2),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.elevated.withValues(alpha: 0.92)
              : AppColors.surface.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.16),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 54,
                height: 44,
                child: Image.asset(
                  imageAsset,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: AppColors.background,
                    child: Icon(
                      fallbackIcon,
                      color: selected
                          ? AppColors.primary
                          : AppColors.secondaryText,
                      size: 22,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.h3(color: AppColors.white)
                        .copyWith(fontSize: 14),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption(
                      color: selected
                          ? AppColors.accent
                          : AppColors.mutedText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VisualVehicleCard extends StatelessWidget {
  const _VisualVehicleCard({
    required this.name,
    required this.voltage,
    required this.connector,
    required this.imageAsset,
    required this.fallbackIcon,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String voltage;
  final String connector;
  final String imageAsset;
  final IconData fallbackIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: selected
              ? AppColors.elevated.withValues(alpha: 0.92)
              : AppColors.surface.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    imageAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: AppColors.background,
                      alignment: Alignment.center,
                      child: Icon(
                        fallbackIcon,
                        color: selected
                            ? AppColors.primary
                            : AppColors.secondaryText,
                        size: 28,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            AppColors.surface.withValues(alpha: 0.85),
                          ],
                          stops: const [0.45, 1.0],
                        ),
                      ),
                    ),
                  ),
                  if (selected)
                    const Positioned(
                      top: 8,
                      right: 8,
                      child: Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.h3(color: AppColors.white).copyWith(
                      fontSize: 14,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$voltage  $connector',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption(
                      color: selected ? AppColors.accent : AppColors.mutedText,
                    ).copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VisualSpecTile extends StatelessWidget {
  const _VisualSpecTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 4,
        ),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.elevated
              : AppColors.surface.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? AppColors.primary : AppColors.secondaryText,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.button(
                  color: selected ? AppColors.white : AppColors.secondaryText,
                ).copyWith(fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VisualConnectorCard extends StatelessWidget {
  const _VisualConnectorCard({
    required this.name,
    required this.subtitle,
    required this.imageAsset,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String subtitle;
  final String imageAsset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.elevated.withValues(alpha: 0.92)
              : AppColors.surface.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 48,
                height: 48,
                child: Image.asset(
                  imageAsset,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: AppColors.background.withValues(alpha: 0.65),
                    child: Icon(
                      Icons.ev_station_rounded,
                      color: selected
                          ? AppColors.primary
                          : AppColors.secondaryText,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: AppTextStyles.h3(color: AppColors.white)
                        .copyWith(fontSize: 14),
                  ),
                  Text(
                    subtitle,
                    style: AppTextStyles.caption(
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.primary,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}
