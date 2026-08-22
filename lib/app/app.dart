import 'dart:async';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../data/repositories/drum_next_repository_impl.dart';
import '../data/repositories/endpoint_preferences_repository_impl.dart';
import '../data/repositories/realtime_repository_impl.dart';
import '../data/services/drum_next_api_service.dart';
import '../data/services/local_network_availability_service.dart';
import '../data/services/projection_socket_service.dart';
import '../ui/core/theme/app_colors.dart';
import '../ui/core/assets/app_assets.dart';
import '../ui/core/theme/app_theme.dart';
import '../ui/core/widgets/app_background.dart';
import '../ui/features/connection/connection_screen.dart';
import 'app_controller.dart';
import 'app_shell.dart';

class EidoluxApp extends StatefulWidget {
  const EidoluxApp({
    super.key,
    this.startInPreview = false,
    this.autoConnect = true,
  });

  final bool startInPreview;
  final bool autoConnect;

  @override
  State<EidoluxApp> createState() => _EidoluxAppState();
}

class _EidoluxAppState extends State<EidoluxApp> with WidgetsBindingObserver {
  late final http.Client _httpClient;
  late final AppController _controller;
  late bool _showShell;
  late bool _bootstrapping;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _httpClient = http.Client();
    final apiService = DrumNextApiService(client: _httpClient);
    final repository = DrumNextRepositoryImpl(apiService: apiService);
    final socketService = ProjectionSocketService();
    final realtimeRepository = RealtimeRepositoryImpl(socketService);
    final endpointPreferences = !widget.startInPreview && widget.autoConnect
        ? EndpointPreferencesRepositoryImpl()
        : null;
    _controller = AppController(
      repository,
      realtimeRepository,
      endpointPreferences,
      LocalNetworkAvailabilityService(),
    );
    _showShell = widget.startInPreview;
    _bootstrapping = !widget.startInPreview && widget.autoConnect;
    if (widget.startInPreview) _controller.enterPreview();
    if (_bootstrapping) {
      Future<void>.microtask(_restoreConnection);
    }
  }

  Future<void> _restoreConnection() async {
    final connected = await _controller.restoreSavedConnection();
    if (!mounted) return;
    setState(() {
      _showShell = connected;
      _bootstrapping = false;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    _httpClient.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_controller.resumeRealtime());
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      unawaited(_controller.suspendRealtime());
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '影光灵宠 · Eidolux',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (_bootstrapping) return const _StartupScreen();
          if (!_showShell) {
            return ConnectionScreen(
              controller: _controller,
              onContinue: () => setState(() => _showShell = true),
            );
          }
          return AppShell(
            controller: _controller,
            onManageConnection: () {
              _controller.disconnect();
              setState(() => _showShell = false);
            },
          );
        },
      ),
    );
  }
}

class _StartupScreen extends StatelessWidget {
  const _StartupScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        assetPath: AppAssets.connectionBackground,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 34,
                height: 34,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: AppColors.jade,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                '正在连接上次使用的设备…',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
