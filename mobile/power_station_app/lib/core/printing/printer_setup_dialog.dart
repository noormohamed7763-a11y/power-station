import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/field_action_button.dart';
import 'receipt_data.dart';
import 'thermal_printer_service.dart';

/// Clean official dialog for pairing/selecting a Bluetooth thermal printer and
/// choosing 58mm vs 80mm paper width with a one-tap Arabic test print.
final class PrinterSetupDialog extends StatefulWidget {
  const PrinterSetupDialog({
    super.key,
    required this.printerService,
  });

  final ThermalPrinterService printerService;

  @override
  State<PrinterSetupDialog> createState() => _PrinterSetupDialogState();
}

final class _PrinterSetupDialogState extends State<PrinterSetupDialog> {
  List<BluetoothPrinterDevice> _devices = const <BluetoothPrinterDevice>[];
  bool _isScanning = false;
  bool _isPrintingTest = false;
  String? _statusMessage;
  late ThermalPaperWidth _paperWidth;
  String? _selectedAddress;
  String? _selectedName;

  @override
  void initState() {
    super.initState();
    final PrinterSettings current = widget.printerService.settings;
    _paperWidth = current.paperWidth;
    _selectedAddress = current.selectedDeviceAddress;
    _selectedName = current.selectedDeviceName;
    _scanDevices();
  }

  Future<void> _scanDevices() async {
    setState(() {
      _isScanning = true;
      _statusMessage = null;
    });
    final List<BluetoothPrinterDevice> found = await widget.printerService.scanPairedPrinters();
    if (!mounted) {
      return;
    }
    setState(() {
      _devices = found;
      _isScanning = false;
      if (found.isEmpty) {
        _statusMessage = 'لم يتم العثور على طابعات بلوتوث مقترنة. يرجى الإقران من إعدادات الهاتف.';
      }
    });
  }

  void _saveSelection() {
    widget.printerService.updateSettings(
      PrinterSettings(
        selectedDeviceName: _selectedName,
        selectedDeviceAddress: _selectedAddress,
        paperWidth: _paperWidth,
      ),
    );
  }

  Future<void> _printTestReceipt() async {
    _saveSelection();
    setState(() {
      _isPrintingTest = true;
      _statusMessage = null;
    });
    try {
      await widget.printerService.printReceipt(
        ReceiptData(
          stationName: 'محطة اختبار الطباعة',
          stationPhone: '777000100',
          localReceiptCode: 'TEST-00-00001',
          collectedAtUtc: DateTime.now().toUtc(),
          subscriberName: 'مشترك تجريبي',
          meterNumber: 'M-0001',
          zoneName: 'حارة النصر',
          previousBalance: 10000,
          amountPaid: 5000,
          remainingBalance: 5000,
          collectorFullName: 'اختبار النظام',
          printCount: 1,
        ),
      );
      if (mounted) {
        setState(() => _statusMessage = 'تم إرسال إيصال الاختبار إلى الطابعة بنجاح.');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _statusMessage = e.toString().replaceFirst('Bad state: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() => _isPrintingTest = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.border, width: 1),
      ),
      title: const Text('إعداد الطابعة الحرارية (Bluetooth)', style: AppTypography.sectionTitle),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Text('مقاس الورق', style: AppTypography.fieldLabel),
            const SizedBox(height: 8),
            SegmentedButton<ThermalPaperWidth>(
              segments: const <ButtonSegment<ThermalPaperWidth>>[
                ButtonSegment<ThermalPaperWidth>(
                  value: ThermalPaperWidth.mm58,
                  label: Text('58mm (الأكثر شيوعاً)'),
                ),
                ButtonSegment<ThermalPaperWidth>(
                  value: ThermalPaperWidth.mm80,
                  label: Text('80mm'),
                ),
              ],
              selected: <ThermalPaperWidth>{_paperWidth},
              onSelectionChanged: (Set<ThermalPaperWidth> selection) {
                setState(() => _paperWidth = selection.first);
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                const Expanded(
                  child: Text('الطابعات المقترنة', style: AppTypography.fieldLabel),
                ),
                TextButton.icon(
                  onPressed: _isScanning ? null : _scanDevices,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('تحديث'),
                ),
              ],
            ),
            if (_isScanning)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              )
            else if (_devices.isNotEmpty)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 160),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _devices.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (BuildContext context, int index) {
                    final BluetoothPrinterDevice device = _devices[index];
                    final bool selected = device.address == _selectedAddress;
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(device.name, style: AppTypography.body),
                      subtitle: Text(device.address, style: AppTypography.numericSmall),
                      trailing: Icon(
                        selected ? Icons.radio_button_checked : Icons.radio_button_off,
                        color: selected ? AppColors.primaryNavy : AppColors.textMuted,
                      ),
                      onTap: () {
                        setState(() {
                          _selectedAddress = device.address;
                          _selectedName = device.name;
                        });
                      },
                    );
                  },
                ),
              ),
            if (_statusMessage != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(_statusMessage!, style: AppTypography.bodySecondary),
            ],
            const SizedBox(height: 16),
            FieldActionButton(
              label: 'طباعة إيصال تجريبي',
              variant: FieldButtonVariant.secondary,
              isLoading: _isPrintingTest,
              onPressed: _selectedAddress == null ? null : _printTestReceipt,
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        TextButton(
          onPressed: () {
            _saveSelection();
            Navigator.of(context).pop();
          },
          child: const Text('حفظ الإعدادات'),
        ),
      ],
    );
  }
}
