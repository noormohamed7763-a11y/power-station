import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/gateway_config_storage.dart';
import '../../../core/theme/gateway_theme.dart';
import '../../../engine/sms_dispatch_engine.dart';
import '../../../engine/sms_sender_transport.dart';
import 'gateway_controller.dart';

final class GatewayConsoleScreen extends ConsumerStatefulWidget {
  const GatewayConsoleScreen({super.key});

  @override
  ConsumerState<GatewayConsoleScreen> createState() => _GatewayConsoleScreenState();
}

final class _GatewayConsoleScreenState extends ConsumerState<GatewayConsoleScreen> {
  late final TextEditingController _serverUrlCtrl;
  late final TextEditingController _apiKeyCtrl;
  bool _obscureApiKey = true;
  bool _controllersSeeded = false;

  @override
  void initState() {
    super.initState();
    _serverUrlCtrl = TextEditingController(text: 'http://10.0.2.2:5000');
    _apiKeyCtrl = TextEditingController();
    Future<void>.microtask(() async {
      await ref.read(gatewayControllerProvider.notifier).initialize();
      if (!mounted) {
        return;
      }
      final GatewayConfig cfg = ref.read(gatewayControllerProvider).config;
      _serverUrlCtrl.text = cfg.serverUrl;
      _apiKeyCtrl.text = cfg.gatewayApiKey;
      _controllersSeeded = true;
    });
  }

  @override
  void dispose() {
    _serverUrlCtrl.dispose();
    _apiKeyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final GatewayUiState state = ref.watch(gatewayControllerProvider);
    if (!_controllersSeeded && state.config.gatewayApiKey.isNotEmpty) {
      _serverUrlCtrl.text = state.config.serverUrl;
      _apiKeyCtrl.text = state.config.gatewayApiKey;
      _controllersSeeded = true;
    }

    final GatewayEngineSnapshot engine = state.engine;

    return Scaffold(
      backgroundColor: GatewayColors.canvas,
      appBar: AppBar(
        title: Text(
          state.stationName != null && state.stationName!.isNotEmpty
              ? 'بوابة رسائل SMS — ${state.stationName}'
              : 'بوابة رسائل المحطة (SMS Gateway)',
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              child: _statusBadge(
                engine.runState.arabicLabel,
                switch (engine.runState) {
                  GatewayRunState.running => GatewayColors.success,
                  GatewayRunState.pausedDueToFailures => GatewayColors.danger,
                  GatewayRunState.stopped => GatewayColors.surface,
                },
                switch (engine.runState) {
                  GatewayRunState.running => GatewayColors.successTint,
                  GatewayRunState.pausedDueToFailures => GatewayColors.dangerTint,
                  GatewayRunState.stopped =>
                    GatewayColors.surface.withValues(alpha: 0.16),
                },
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          // Crimson Pause Alert Banner
          if (engine.isPaused) ...<Widget>[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: GatewayColors.dangerTint,
                borderRadius: const BorderRadius.all(Radius.circular(10)),
                border: Border.all(color: GatewayColors.danger, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    engine.pauseReasonArabic ??
                        'توقفت البوابة تلقائياً بعد 5 إخفاقات متتالية أو بإيقاف من السيرفر — تحقق من رصيد الباقة ثم اضغط استئناف',
                    style: GatewayTypography.bodySecondary.copyWith(
                      color: GatewayColors.danger,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: GatewayColors.danger,
                        foregroundColor: GatewayColors.surface,
                      ),
                      onPressed: () {
                        unawaited(
                          ref.read(gatewayControllerProvider.notifier).startGateway(),
                        );
                      },
                      icon: const Icon(Icons.play_arrow_outlined),
                      label: const Text('استئناف التشغيل'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          if (state.feedbackMessage != null) ...<Widget>[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: state.feedbackIsError
                    ? GatewayColors.dangerTint
                    : GatewayColors.successTint,
                borderRadius: const BorderRadius.all(Radius.circular(8)),
                border: Border.all(
                  color: state.feedbackIsError
                      ? GatewayColors.danger
                      : GatewayColors.success,
                ),
              ),
              child: Text(
                state.feedbackMessage!,
                style: GatewayTypography.bodySecondary.copyWith(
                  color: state.feedbackIsError
                      ? GatewayColors.danger
                      : GatewayColors.success,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          if (engine.lastNetworkError != null) ...<Widget>[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: GatewayColors.warningTint,
                borderRadius: const BorderRadius.all(Radius.circular(8)),
                border: Border.all(color: GatewayColors.warning),
              ),
              child: Text(
                engine.lastNetworkError!,
                style: GatewayTypography.bodySecondary.copyWith(
                  color: GatewayColors.warning,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // 1. Dispatch Control & Dual-SIM Card
          _sectionCard(
            title: 'التحكم بالتشغيل وتوزيع الشرائح (Dual-SIM)',
            trailing: engine.isRunning && engine.nextDispatchCountdownSeconds > 0
                ? _statusBadge(
                    'الإرسال التالي خلال ${engine.nextDispatchCountdownSeconds} ثانية',
                    GatewayColors.warning,
                    GatewayColors.warningTint,
                  )
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _metricBox(
                        label: 'مرسلة',
                        value: engine.sentCount,
                        color: GatewayColors.success,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _metricBox(
                        label: 'فاشلة',
                        value: engine.failedCount,
                        color: engine.failedCount > 0
                            ? GatewayColors.danger
                            : GatewayColors.primaryNavy,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _metricBox(
                        label: 'الإخفاقات المتتالية',
                        value: engine.consecutiveFailures,
                        color: engine.consecutiveFailures > 0
                            ? GatewayColors.warning
                            : GatewayColors.primaryNavy,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text('نظام اختيار شريحة الإرسال', style: GatewayTypography.fieldLabel),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: SimSelectionMode.values.map((SimSelectionMode mode) {
                    final bool selected = state.config.simSelectionMode == mode;
                    return ChoiceChip(
                      label: Text(mode.arabicLabel),
                      selected: selected,
                      selectedColor: GatewayColors.primaryNavy,
                      labelStyle: TextStyle(
                        fontFamily: GatewayTypography.fontFamily,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? GatewayColors.surface
                            : GatewayColors.textPrimary,
                      ),
                      onSelected: (_) => ref
                          .read(gatewayControllerProvider.notifier)
                          .setSimSelectionMode(mode),
                    );
                  }).toList(growable: false),
                ),
                if (engine.activeSimSlots.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: engine.activeSimSlots
                        .map(
                          (SimSlotInfo slot) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: GatewayColors.canvas,
                              borderRadius: const BorderRadius.all(Radius.circular(6)),
                              border: Border.all(color: GatewayColors.border),
                            ),
                            child: Text(
                              '${slot.badgeLabel}: ${slot.carrierName}',
                              style: GatewayTypography.numericSmall,
                            ),
                          ),
                        )
                        .toList(growable: false),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: engine.isRunning
                      ? OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: GatewayColors.danger,
                            side: const BorderSide(color: GatewayColors.danger),
                            minimumSize: const Size.fromHeight(52),
                          ),
                          onPressed: () {
                            unawaited(
                              ref.read(gatewayControllerProvider.notifier).stopGateway(),
                            );
                          },
                          icon: const Icon(Icons.pause_circle_outline),
                          label: const Text('إيقاف مؤقت'),
                        )
                      : ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                          ),
                          onPressed: () async {
                            await ref.read(gatewayControllerProvider.notifier).saveSettings(
                                  serverUrl: _serverUrlCtrl.text,
                                  apiKey: _apiKeyCtrl.text,
                                );
                            unawaited(
                              ref.read(gatewayControllerProvider.notifier).startGateway(),
                            );
                          },
                          icon: const Icon(Icons.play_arrow_outlined),
                          label: const Text('تشغيل البوابة'),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 2. Connection & Key Card
          _sectionCard(
            title: 'إعدادات الاتصال ومفتاح البوابة',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Text('رابط الخادم', style: GatewayTypography.fieldLabel),
                const SizedBox(height: 6),
                TextField(
                  controller: _serverUrlCtrl,
                  enabled: !engine.isRunning,
                  textDirection: TextDirection.ltr,
                  style: GatewayTypography.numericSmall,
                  decoration: const InputDecoration(
                    hintText: 'https://api.station.example',
                  ),
                ),
                const SizedBox(height: 12),
                const Text('مفتاح البوابة (X-Gateway-Key)', style: GatewayTypography.fieldLabel),
                const SizedBox(height: 6),
                TextField(
                  controller: _apiKeyCtrl,
                  enabled: !engine.isRunning,
                  obscureText: _obscureApiKey,
                  textDirection: TextDirection.ltr,
                  style: GatewayTypography.numericSmall,
                  decoration: InputDecoration(
                    hintText: 'psgw_...',
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscureApiKey = !_obscureApiKey),
                      icon: Icon(
                        _obscureApiKey ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        size: 20,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: engine.isRunning
                            ? null
                            : () => ref.read(gatewayControllerProvider.notifier).saveSettings(
                                  serverUrl: _serverUrlCtrl.text,
                                  apiKey: _apiKeyCtrl.text,
                                ),
                        child: const Text('حفظ الإعدادات'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: state.isTestingConnection
                            ? null
                            : () => ref
                                .read(gatewayControllerProvider.notifier)
                                .testConnection(
                                  serverUrl: _serverUrlCtrl.text,
                                  apiKey: _apiKeyCtrl.text,
                                ),
                        child: Text(
                          state.isTestingConnection ? 'جارٍ الفحص...' : 'اختبار الاتصال',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3. Live Dispatch Activity Log
          _sectionCard(
            title: 'سجل الإرسال المباشر (${engine.recentLogs.length})',
            child: engine.recentLogs.isEmpty
                ? const Text(
                    'لا توجد عمليات إرسال مسجلة في هذه الجلسة بعد.',
                    style: GatewayTypography.bodySecondary,
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: engine.recentLogs.length,
                    separatorBuilder: (_, _) => const Divider(height: 16),
                    itemBuilder: (BuildContext context, int index) {
                      final GatewayDispatchLogEntry log = engine.recentLogs[index];
                      final String timeStr =
                          log.timestampUtc.toLocal().toString().substring(11, 19);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Text(timeStr, style: GatewayTypography.numericSmall),
                              const SizedBox(width: 8),
                              _statusBadge(
                                log.simBadge,
                                GatewayColors.primaryNavy,
                                GatewayColors.canvas,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${log.recipientPhone}  •  ${log.messageType.arabicLabel}',
                                  style: GatewayTypography.numericSmall.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              _statusBadge(
                                log.succeeded ? 'تم الإرسال' : 'فشل',
                                log.succeeded
                                    ? GatewayColors.success
                                    : GatewayColors.danger,
                                log.succeeded
                                    ? GatewayColors.successTint
                                    : GatewayColors.dangerTint,
                              ),
                            ],
                          ),
                          if (!log.succeeded &&
                              log.errorReason != null &&
                              log.errorReason!.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 4),
                            Text(
                              'السبب: ${log.errorReason}',
                              style: GatewayTypography.caption.copyWith(
                                color: GatewayColors.danger,
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required Widget child,
    Widget? trailing,
  }) =>
      Container(
        decoration: BoxDecoration(
          color: GatewayColors.surface,
          borderRadius: const BorderRadius.all(Radius.circular(10)),
          border: Border.all(color: GatewayColors.border, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: <Widget>[
                  Expanded(child: Text(title, style: GatewayTypography.sectionTitle)),
                  if (trailing != null) trailing,
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(padding: const EdgeInsets.all(16), child: child),
          ],
        ),
      );

  Widget _metricBox({
    required String label,
    required int value,
    required Color color,
  }) =>
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: GatewayColors.canvas,
          borderRadius: const BorderRadius.all(Radius.circular(8)),
          border: Border.all(color: GatewayColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(label, style: GatewayTypography.caption),
            const SizedBox(height: 4),
            Text(
              '$value',
              style: GatewayTypography.metricLarge.copyWith(color: color),
            ),
          ],
        ),
      );

  Widget _statusBadge(String text, Color fg, Color bg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.all(Radius.circular(6)),
          border: Border.all(color: fg.withValues(alpha: 0.45)),
        ),
        child: Text(
          text,
          style: GatewayTypography.caption.copyWith(
            color: fg,
            fontWeight: FontWeight.w700,
            fontFeatures: GatewayTypography.tabularFeatures,
          ),
        ),
      );
}
