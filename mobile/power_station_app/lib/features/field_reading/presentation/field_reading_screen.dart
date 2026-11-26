import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/domain_enums.dart';
import '../../../core/extensions/currency_extensions.dart';
import '../../../core/extensions/yemeni_string_extensions.dart';
import '../../../core/tariff/local_anomaly_detector.dart';
import '../../../core/tariff/local_tariff_engine.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/field_action_button.dart';
import '../../../core/widgets/rial_amount_text.dart';
import '../../../database/app_database.dart';
import '../../collection/presentation/collection_controller.dart';
import 'field_reading_controller.dart';
import 'meter_replacement_dialog.dart';

typedef StreetCollectionCallback = void Function(
  int subscriberId,
  StreetReadingSnapshot snapshot,
);

final class FieldReadingScreen extends ConsumerStatefulWidget {
  const FieldReadingScreen({
    super.key,
    this.onCollectImmediately,
  });

  final StreetCollectionCallback? onCollectImmediately;

  @override
  ConsumerState<FieldReadingScreen> createState() => _FieldReadingScreenState();
}

final class _FieldReadingScreenState extends ConsumerState<FieldReadingScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() => ref.read(fieldReadingControllerProvider.notifier).loadRoutes());
  }

  Future<void> _openReadingEntrySheet(LocalSubscriber subscriber) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (BuildContext sheetContext) => _ReadingEntrySheet(
        subscriber: subscriber,
        onCollectImmediately: widget.onCollectImmediately,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final FieldReadingState state = ref.watch(fieldReadingControllerProvider);
    final List<LocalSubscriber> visible = state.visibleSubscribers;

    return Column(
      children: <Widget>[
        // Zone selector strip + progress & filter
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (state.zones.isNotEmpty)
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: state.zones.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (BuildContext context, int index) {
                      final ZoneOption zone = state.zones[index];
                      final bool selected = zone.id == state.selectedZoneId;
                      return ChoiceChip(
                        label: Text(zone.name),
                        selected: selected,
                        selectedColor: AppColors.primaryNavy,
                        labelStyle: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontWeight: FontWeight.w700,
                          color: selected ? AppColors.surface : AppColors.textPrimary,
                        ),
                        onSelected: (_) => ref
                            .read(fieldReadingControllerProvider.notifier)
                            .loadRoutes(zoneId: zone.id),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'تمت قراءة ${state.readCount} من ${state.subscribers.length} مشترك',
                      style: AppTypography.bodySecondary.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: AppTypography.tabularFeatures,
                      ),
                    ),
                  ),
                  SegmentedButton<bool>(
                    segments: const <ButtonSegment<bool>>[
                      ButtonSegment<bool>(value: false, label: Text('الكل')),
                      ButtonSegment<bool>(value: true, label: Text('لم يُقرأ بعد')),
                    ],
                    selected: <bool>{state.unreadOnly},
                    onSelectionChanged: (Set<bool> selection) {
                      ref
                          .read(fieldReadingControllerProvider.notifier)
                          .setUnreadOnly(selection.first);
                    },
                  ),
                ],
              ),
              if (state.subscribers.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: const BorderRadius.all(Radius.circular(4)),
                  child: LinearProgressIndicator(
                    value: state.readCount / state.subscribers.length,
                    minHeight: 6,
                    backgroundColor: AppColors.border,
                    valueColor: const AlwaysStoppedAnimation<Color>(AppColors.success),
                  ),
                ),
              ],
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
              : visible.isEmpty
                  ? const Center(
                      child: Text(
                        'لا يوجد مشتركون في هذا المسار.',
                        style: AppTypography.bodySecondary,
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: visible.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (BuildContext context, int index) {
                        final LocalSubscriber sub = visible[index];
                        final bool isRead = state.readSubscriberIds.contains(sub.id);
                        return InkWell(
                          borderRadius: const BorderRadius.all(Radius.circular(10)),
                          onTap: () => _openReadingEntrySheet(sub),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: const BorderRadius.all(Radius.circular(10)),
                              border: Border.all(
                                color: isRead ? AppColors.success : AppColors.border,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: <Widget>[
                                Container(
                                  width: 34,
                                  height: 34,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: isRead ? AppColors.successTint : AppColors.canvas,
                                    borderRadius: const BorderRadius.all(Radius.circular(6)),
                                    border: Border.all(
                                      color: isRead ? AppColors.success : AppColors.border,
                                    ),
                                  ),
                                  child: Text(
                                    '${sub.routeSequence}',
                                    style: AppTypography.numericSmall.copyWith(
                                      color: isRead ? AppColors.success : AppColors.primaryNavy,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(sub.fullName, style: AppTypography.sectionTitle),
                                      const SizedBox(height: 2),
                                      Text(
                                        'عداد: ${sub.meterNumber}  •  السابقة: ${sub.lastMeterReading.toStringAsFixed(2)}',
                                        style: AppTypography.numericSmall,
                                      ),
                                    ],
                                  ),
                                ),
                                RialAmountText(amount: sub.cachedBalance),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}

final class _ReadingEntrySheet extends ConsumerStatefulWidget {
  const _ReadingEntrySheet({
    required this.subscriber,
    this.onCollectImmediately,
  });

  final LocalSubscriber subscriber;
  final StreetCollectionCallback? onCollectImmediately;

  @override
  ConsumerState<_ReadingEntrySheet> createState() => _ReadingEntrySheetState();
}

final class _ReadingEntrySheetState extends ConsumerState<_ReadingEntrySheet> {
  final TextEditingController _readingController = TextEditingController();
  late LocalSubscriber _activeSubscriber;
  ReadingStatus _status = ReadingStatus.normal;
  LocalTariffResult? _preview;
  LocalAnomalyEvaluation? _anomalyEvaluation;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _activeSubscriber = widget.subscriber;
    _recomputePreview();
  }

  @override
  void dispose() {
    _readingController.dispose();
    super.dispose();
  }

  double? _parseNumber(String raw) {
    final String ascii = raw.normalizeDigits().trim();
    return double.tryParse(ascii);
  }

  Future<void> _openMeterReplacement() async {
    final LocalSubscriber? updated = await MeterReplacementDialog.show(
      context,
      subscriber: _activeSubscriber,
    );
    if (updated != null && mounted) {
      setState(() {
        _activeSubscriber = updated;
        _validationError = null;
      });
      await _recomputePreview();
    }
  }

  Future<void> _recomputePreview() async {
    final double? parsed = _parseNumber(_readingController.text);
    if (_status == ReadingStatus.normal) {
      if (parsed == null) {
        setState(() {
          _preview = null;
          _anomalyEvaluation = null;
          _validationError = null;
        });
        return;
      }
      if (parsed < _activeSubscriber.lastMeterReading) {
        setState(() {
          _preview = null;
          _anomalyEvaluation = null;
          _validationError = 'القراءة الحالية لا يمكن أن تكون أقل من القراءة السابقة.';
        });
        return;
      }
    }

    final double effectiveCurrent = _status == ReadingStatus.normal
        ? (parsed ?? _activeSubscriber.lastMeterReading)
        : _activeSubscriber.lastMeterReading;
    final double? estimated = _status == ReadingStatus.faultyMeter ? (parsed ?? 0) : null;

    final FieldReadingController controller = ref.read(fieldReadingControllerProvider.notifier);
    final LocalTariffResult result = await controller.previewBill(
      subscriber: _activeSubscriber,
      currentReading: effectiveCurrent,
      status: _status,
      estimatedConsumption: estimated,
    );

    final LocalAnomalyEvaluation anomaly = await controller.evaluateAnomaly(
      subscriber: _activeSubscriber,
      currentReading: effectiveCurrent,
      status: _status,
    );

    if (mounted) {
      setState(() {
        _preview = result;
        _anomalyEvaluation = anomaly;
        _validationError = null;
      });
    }
  }

  Future<void> _save({required bool collectAfter}) async {
    final double? parsed = _parseNumber(_readingController.text);
    if (_status == ReadingStatus.normal &&
        (parsed == null || parsed < _activeSubscriber.lastMeterReading)) {
      setState(
        () => _validationError =
            'يرجى إدخال قراءة حالية صحيحة أكبر من أو تساوي القراءة السابقة.',
      );
      return;
    }

    final LocalReadingsQueueData? saved =
        await ref.read(fieldReadingControllerProvider.notifier).submitReading(
              subscriber: _activeSubscriber,
              currentReading: _status == ReadingStatus.normal
                  ? parsed!
                  : _activeSubscriber.lastMeterReading,
              status: _status,
              estimatedConsumption:
                  _status == ReadingStatus.faultyMeter ? (parsed ?? 0) : null,
            );

    if (saved == null || !mounted) {
      return;
    }

    Navigator.of(context).pop();

    if (collectAfter && widget.onCollectImmediately != null) {
      widget.onCollectImmediately!(
        _activeSubscriber.id,
        StreetReadingSnapshot(
          previousReading: saved.previousReading,
          currentReading: saved.currentReading,
          consumption: saved.consumption,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isSubmitting = ref.watch(fieldReadingControllerProvider).isSubmitting;
    final double? parsed = _parseNumber(_readingController.text);
    final double consumption = switch (_status) {
      ReadingStatus.normal => parsed != null && parsed >= _activeSubscriber.lastMeterReading
          ? parsed - _activeSubscriber.lastMeterReading
          : 0,
      ReadingStatus.closedHouse => 0,
      ReadingStatus.faultyMeter => parsed ?? 0,
    };

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(_activeSubscriber.fullName, style: AppTypography.displayTitle),
                      Text(
                        'عداد: ${_activeSubscriber.meterNumber}  •  القراءة السابقة: ${_activeSubscriber.lastMeterReading.toStringAsFixed(2)} ك.و',
                        style: AppTypography.numericSmall,
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  onPressed: isSubmitting ? null : _openMeterReplacement,
                  icon: const Icon(Icons.swap_horiz, size: 18),
                  label: const Text('تبديل / تصفير العداد'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SegmentedButton<ReadingStatus>(
              segments: const <ButtonSegment<ReadingStatus>>[
                ButtonSegment<ReadingStatus>(
                    value: ReadingStatus.normal, label: Text('قراءة طبيعية')),
                ButtonSegment<ReadingStatus>(
                    value: ReadingStatus.closedHouse, label: Text('منزل مغلق')),
                ButtonSegment<ReadingStatus>(
                    value: ReadingStatus.faultyMeter, label: Text('عداد تالف')),
              ],
              selected: <ReadingStatus>{_status},
              onSelectionChanged: (Set<ReadingStatus> selection) {
                setState(() => _status = selection.first);
                _recomputePreview();
              },
            ),
            const SizedBox(height: 14),
            if (_status != ReadingStatus.closedHouse) ...<Widget>[
              Text(
                _status == ReadingStatus.normal
                    ? 'القراءة الحالية (ك.و)'
                    : 'الاستهلاك التقديري (ك.و)',
                style: AppTypography.fieldLabel,
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _readingController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => _recomputePreview(),
                style: AppTypography.amountMedium,
                decoration: InputDecoration(
                  hintText: _status == ReadingStatus.normal
                      ? 'أكبر من أو تساوي ${_activeSubscriber.lastMeterReading.toStringAsFixed(2)}'
                      : 'متوسط آخر 4 قراءات',
                ),
              ),
            ],
            if (_validationError != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                _validationError!,
                style: AppTypography.bodySecondary.copyWith(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (_anomalyEvaluation != null &&
                _anomalyEvaluation!.hasAnomaly &&
                _anomalyEvaluation!.arabicWarning != null) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warningTint,
                  borderRadius: const BorderRadius.all(Radius.circular(8)),
                  border: Border.all(color: AppColors.warning, width: 1),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(Icons.warning_amber_rounded,
                        color: AppColors.warning, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _anomalyEvaluation!.arabicWarning!,
                        style: AppTypography.bodySecondary.copyWith(
                          color: AppColors.warning,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (_preview != null) ...<Widget>[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: const BorderRadius.all(Radius.circular(8)),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: <Widget>[
                    _previewRow('الاستهلاك (ك.و):', consumption.toStringAsFixed(2)),
                    _previewRow('سعر الوحدة:', _preview!.appliedUnitPrice.toYemeniRial()),
                    _previewRow('الرسوم الثابتة:', _preview!.fixedFees.toYemeniRial()),
                    const Divider(height: 14),
                    _previewRow(
                      'إجمالي الفاتورة:',
                      _preview!.totalInvoiceAmount.toYemeniRial(),
                      bold: true,
                    ),
                    _previewRow(
                      'الرصيد الجديد:',
                      (_activeSubscriber.cachedBalance + _preview!.totalInvoiceAmount)
                          .toYemeniRial(),
                      bold: true,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            FieldActionButton(
              label: 'حفظ القراءة فقط',
              variant: FieldButtonVariant.secondary,
              isLoading: isSubmitting,
              onPressed: _preview != null ? () => _save(collectAfter: false) : null,
            ),
            const SizedBox(height: 10),
            FieldActionButton(
              label: 'حفظ + تحصيل فوري في الشارع',
              icon: Icons.payments_outlined,
              isLoading: isSubmitting,
              onPressed: _preview != null ? () => _save(collectAfter: true) : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _previewRow(String label, String value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(label, style: bold ? AppTypography.fieldLabel : AppTypography.bodySecondary),
            Text(
              value,
              style: (bold ? AppTypography.amountMedium : AppTypography.numericSmall),
            ),
          ],
        ),
      );
}
