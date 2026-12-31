import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/constants/app_colors.dart';
import 'core/services/firestore_service.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _BootstrapApp());
}

class _BootstrapState {
  const _BootstrapState({required this.repository, this.startupWarning});

  final AppRepository repository;
  final String? startupWarning;
}

class _BootstrapApp extends StatefulWidget {
  const _BootstrapApp();

  @override
  State<_BootstrapApp> createState() => _BootstrapAppState();
}

class _BootstrapAppState extends State<_BootstrapApp> {
  static const bool _enableWebMaps = bool.fromEnvironment(
    'ENABLE_WEB_MAPS',
    defaultValue: true,
  );

  late final Future<_BootstrapState> _startupFuture = _prepareStartup();
  AppRepository? _resolvedRepository;

  @override
  void dispose() {
    _resolvedRepository?.dispose();
    super.dispose();
  }

  Future<_BootstrapState> _prepareStartup() async {
    String? startupWarning;
    var firebaseInitialized = false;
    final options = DefaultFirebaseOptions.currentPlatform;
    if (options.apiKey.trim().isEmpty) {
      startupWarning =
          'Firebase API key is not configured. Running in local mode.';
    } else {
      try {
        await Firebase.initializeApp(
          options: options,
        ).timeout(const Duration(seconds: 4));
        firebaseInitialized = Firebase.apps.isNotEmpty;
      } catch (_) {
        startupWarning =
            'Firebase initialization failed. Running in local mode.';
      }
    }

    final repository = AppRepository(useRemoteDb: firebaseInitialized);
    unawaited(repository.seedDefaults());
    _resolvedRepository = repository;

    return _BootstrapState(
      repository: repository,
      startupWarning: startupWarning,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_BootstrapState>(
      future: _startupFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const MaterialApp(
            title: 'NexVolt',
            debugShowCheckedModeBanner: false,
            home: ColoredBox(color: AppColors.background),
          );
        }

        final state = snapshot.data;
        if (state == null) {
          return NexvoltApp(
            repository: AppRepository(useRemoteDb: false),
            startupWarning: 'Startup failed. Running in local mode.',
            enableMaps: !kIsWeb || _enableWebMaps,
          );
        }

        return NexvoltApp(
          repository: state.repository,
          startupWarning: state.startupWarning,
          enableMaps: !kIsWeb || _enableWebMaps,
        );
      },
    );
  }
}
