import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'core/services/firestore_service.dart';
import 'core/services/local_auth_service.dart';
import 'core/services/session_timeout_service.dart';
import 'core/theme/app_settings_controller.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_tokens.dart';
import 'routes/app_router.dart';
import 'widgets/shad_feedback.dart';

class NexvoltApp extends StatefulWidget {
  const NexvoltApp({
    super.key,
    this.repository,
    this.startupWarning,
    this.enableMaps = true,
    this.settingsController,
    this.sessionTimeoutService,
  });

  final AppRepository? repository;
  final String? startupWarning;
  final bool enableMaps;
  final AppSettingsController? settingsController;
  final SessionTimeoutService? sessionTimeoutService;

  @override
  State<NexvoltApp> createState() => _NexvoltAppState();
}

class _NexvoltAppState extends State<NexvoltApp> with WidgetsBindingObserver {
  late final AppRepository _repository;
  late final bool _ownsRepository;
  late final AppSettingsController _settings;
  late final bool _ownsSettings;
  late final SessionTimeoutService _sessionTimeout;
  late final bool _ownsSessionTimeout;
  late final GoRouter _router;
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsRepository = widget.repository == null;
    _repository = widget.repository ?? AppRepository(useRemoteDb: true);
    _ownsSettings = widget.settingsController == null;
    _settings = widget.settingsController ?? AppSettingsController();
    _ownsSessionTimeout = widget.sessionTimeoutService == null;
    _sessionTimeout = widget.sessionTimeoutService ?? SessionTimeoutService();
    _sessionTimeout.onSessionExpired = _handleSessionExpired;
    LocalAuthService.attachSessionTimeout(_sessionTimeout);
    LocalAuthService.authStateNotifier.addListener(_handleAuthStateChanged);
    if (LocalAuthService.isSignedIn) {
      unawaited(_repository.seedDefaults());
    }

    _router = AppRouter.createRouter(
      repository: _repository,
      startupWarning: widget.startupWarning,
      enableMaps: widget.enableMaps,
      isSignedInOverride: () => LocalAuthService.isSignedIn,
      refreshListenable: LocalAuthService.authStateNotifier,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _sessionTimeout.checkExpiration();
    }
  }

  void _handleAuthStateChanged() {
    if (LocalAuthService.isSignedIn) {
      unawaited(_repository.seedDefaults());
    } else {
      _repository.clearUserCache();
    }
  }

  Future<void> _handleSessionExpired() async {
    await LocalAuthService.signOut();
    _repository.clearUserCache();
    if (!mounted) return;
    _router.go('/login');
    final messenger = _scaffoldMessengerKey.currentState;
    if (messenger != null) {
      ShadToast.showWithMessenger(
        messenger,
        title: 'Your session expired after 15 minutes. Please sign in again.',
        variant: ShadVariant.warning,
      );
    }
  }

  @override
  void dispose() {
    LocalAuthService.authStateNotifier.removeListener(_handleAuthStateChanged);
    WidgetsBinding.instance.removeObserver(this);
    LocalAuthService.attachSessionTimeout(null);
    if (_ownsSessionTimeout) {
      _sessionTimeout.dispose();
    } else {
      _sessionTimeout.onSessionExpired = null;
    }
    _router.dispose();
    if (_ownsRepository) {
      _repository.dispose();
    }
    if (_ownsSettings) {
      _settings.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppSettingsScope(
      controller: _settings,
      child: AnimatedBuilder(
        animation: _settings,
        builder: (context, _) {
          return Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => _sessionTimeout.recordActivity(),
            onPointerSignal: (_) => _sessionTimeout.recordActivity(),
            child: MaterialApp.router(
              scaffoldMessengerKey: _scaffoldMessengerKey,
              title: 'NexVolt',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: _settings.themeMode,
              locale: _settings.locale,
              supportedLocales: const [Locale('en'), Locale('si'), Locale('ta')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              routerConfig: _router,
              builder: widget.startupWarning == null
                  ? null
                  : (context, child) => Column(
                      children: [
                        Material(
                          color: NexvoltColors.warning,
                          child: SafeArea(
                            bottom: false,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.xs + 2,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.warning_amber_rounded,
                                    size: 16,
                                    color: Colors.black,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      widget.startupWarning!,
                                      style: const TextStyle(
                                        color: Colors.black,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(child: child ?? const SizedBox.shrink()),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }
}
