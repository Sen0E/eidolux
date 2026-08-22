import 'package:flutter/material.dart';

import '../../../app/app_controller.dart';
import '../../core/assets/app_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_status_pill.dart';
import '../../core/widgets/mascot_image.dart';

class ConnectionScreen extends StatefulWidget {
  const ConnectionScreen({
    super.key,
    required this.controller,
    required this.onContinue,
  });

  final AppController controller;
  final VoidCallback onContinue;

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  late final TextEditingController _endpointController;
  String? _error;

  @override
  void initState() {
    super.initState();
    _endpointController = TextEditingController(
      text: widget.controller.endpoint.isNotEmpty
          ? widget.controller.endpoint
          : const String.fromEnvironment(
              'DRUMNEXT_DEFAULT_BASE_URL',
              defaultValue: '192.168.1.129:8000',
            ),
    );
  }

  @override
  void dispose() {
    _endpointController.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    FocusScope.of(context).unfocus();
    if (_endpointController.text.trim().isEmpty) {
      setState(() => _error = '请输入设备 IP 地址或完整 URL');
      return;
    }
    setState(() => _error = null);
    final connected = await widget.controller.connect(_endpointController.text);
    if (!mounted) return;
    if (connected) {
      widget.onContinue();
    } else {
      setState(() => _error = widget.controller.lastError ?? '连接失败，请重试');
    }
  }

  void _preview() {
    widget.controller.enterPreview();
    widget.onContinue();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        key: const Key('appVisualSurface'),
        assetPath: AppAssets.connectionBackground,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 470),
                child: Column(
                  children: [
                    const AppStatusPill(
                      icon: Icons.wifi_tethering_rounded,
                      label: '局域网设备连接',
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: 220,
                      height: 158,
                      child: MascotImage(
                        assetPath: _error != null
                            ? AppAssets.catSad
                            : widget.controller.connecting
                            ? AppAssets.catThinking
                            : AppAssets.catIdle,
                        semanticLabel: widget.controller.connecting
                            ? '蓝猫正在连接设备'
                            : _error != null
                            ? '蓝猫提示连接失败'
                            : '蓝猫等待连接设备',
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '影光灵宠',
                      style: Theme.of(context).textTheme.displaySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '连接空灵鼓投影设备，开始一场沉浸练习',
                      style: Theme.of(context).textTheme.bodyLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 22),
                    AppCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.jadeMist,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: const Icon(
                                  Icons.hub_outlined,
                                  size: 20,
                                  color: AppColors.jade,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '连接设备',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text('请确保手机与 DrumNext 设备处于同一局域网。'),
                          const SizedBox(height: 18),
                          TextField(
                            key: const Key('endpointField'),
                            controller: _endpointController,
                            enabled: !widget.controller.connecting,
                            keyboardType: TextInputType.url,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _connect(),
                            decoration: InputDecoration(
                              labelText: '设备地址',
                              hintText: '192.168.1.129:8000',
                              errorText: _error,
                              prefixIcon: const Icon(Icons.lan_outlined),
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            '支持设备 IP、IP:端口或完整 URL',
                            style: Theme.of(
                              context,
                            ).textTheme.bodyMedium?.copyWith(fontSize: 12),
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            key: const Key('connectButton'),
                            onPressed: widget.controller.connecting
                                ? null
                                : _connect,
                            icon: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              child: widget.controller.connecting
                                  ? const SizedBox.square(
                                      key: ValueKey('connectingIndicator'),
                                      dimension: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.link,
                                      key: ValueKey('connectIcon'),
                                    ),
                            ),
                            label: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              child: Text(
                                widget.controller.connecting
                                    ? '正在验证设备…'
                                    : '连接设备',
                                key: ValueKey(widget.controller.connecting),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            key: const Key('previewButton'),
                            onPressed: widget.controller.connecting
                                ? null
                                : _preview,
                            child: const Text('暂不连接，预览界面'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const AppStatusPill(
                      icon: Icons.shield_outlined,
                      label: '仅限可信局域网使用',
                      active: false,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
