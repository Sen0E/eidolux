import 'package:flutter/material.dart';

import '../../../app/app_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/asset_placeholder.dart';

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
  final _endpointController = TextEditingController(
    text: const String.fromEnvironment(
      'DRUMNEXT_DEFAULT_BASE_URL',
      defaultValue: '192.168.1.129:8000',
    ),
  );
  String? _error;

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
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 470),
                child: Column(
                  children: [
                    const SizedBox(
                      width: 170,
                      child: AssetPlaceholder(
                        type: AssetPlaceholderType.mascot,
                        label: '品牌角色占位',
                      ),
                    ),
                    const SizedBox(height: 20),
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
                    const SizedBox(height: 28),
                    AppCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.hub_outlined,
                                color: AppColors.jade,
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
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            key: const Key('connectButton'),
                            onPressed: widget.controller.connecting
                                ? null
                                : _connect,
                            icon: widget.controller.connecting
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.white,
                                    ),
                                  )
                                : const Icon(Icons.link),
                            label: Text(
                              widget.controller.connecting ? '正在验证设备…' : '连接设备',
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.shield_outlined,
                          size: 16,
                          color: AppColors.inkSoft,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '仅用于可信局域网，当前服务不应暴露到公网',
                            style: Theme.of(context).textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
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
