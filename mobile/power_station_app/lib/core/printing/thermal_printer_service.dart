import 'package:flutter/services.dart';

import 'esc_pos_raster_encoder.dart';
import 'receipt_bitmap_renderer.dart';
import 'receipt_data.dart';

final class BluetoothPrinterDevice {
  const BluetoothPrinterDevice({
    required this.name,
    required this.address,
  });

  final String name;
  final String address;
}

final class PrinterSettings {
  const PrinterSettings({
    this.selectedDeviceName,
    this.selectedDeviceAddress,
    this.paperWidth = ThermalPaperWidth.mm58,
  });

  final String? selectedDeviceName;
  final String? selectedDeviceAddress;
  final ThermalPaperWidth paperWidth;

  bool get hasSelectedPrinter =>
      selectedDeviceAddress != null && selectedDeviceAddress!.isNotEmpty;

  PrinterSettings copyWith({
    String? selectedDeviceName,
    String? selectedDeviceAddress,
    ThermalPaperWidth? paperWidth,
  }) =>
      PrinterSettings(
        selectedDeviceName: selectedDeviceName ?? this.selectedDeviceName,
        selectedDeviceAddress: selectedDeviceAddress ?? this.selectedDeviceAddress,
        paperWidth: paperWidth ?? this.paperWidth,
      );
}

abstract interface class ThermalPrinterTransport {
  Future<List<BluetoothPrinterDevice>> getPairedDevices();
  Future<void> connect(String address);
  Future<void> writeBytes(Uint8List bytes);
  Future<void> disconnect();
}

/// Clean Android Bluetooth Classic SPP MethodChannel bridge (zero third-party Gradle conflicts).
final class MethodChannelBluetoothTransport implements ThermalPrinterTransport {
  const MethodChannelBluetoothTransport({
    MethodChannel channel = const MethodChannel('com.powerstation/thermal_printer'),
  }) : _channel = channel;

  final MethodChannel _channel;

  @override
  Future<List<BluetoothPrinterDevice>> getPairedDevices() async {
    try {
      final List<Object?>? raw = await _channel.invokeMethod<List<Object?>>('getPairedDevices');
      if (raw == null) {
        return const <BluetoothPrinterDevice>[];
      }
      final List<BluetoothPrinterDevice> devices = <BluetoothPrinterDevice>[];
      for (final Object? item in raw) {
        if (item is Map<Object?, Object?>) {
          final String? name = item['name'] as String?;
          final String? address = item['address'] as String?;
          if (address != null && address.isNotEmpty) {
            devices.add(BluetoothPrinterDevice(name: name ?? address, address: address));
          }
        }
      }
      return devices;
    } on MissingPluginException {
      return const <BluetoothPrinterDevice>[];
    }
  }

  @override
  Future<void> connect(String address) async {
    try {
      await _channel.invokeMethod<void>('connect', <String, Object?>{'address': address});
    } on MissingPluginException {
      throw StateError('وحدة البلوتوث غير متاحة على هذا الجهاز.');
    }
  }

  @override
  Future<void> writeBytes(Uint8List bytes) async {
    try {
      await _channel.invokeMethod<void>('writeBytes', <String, Object?>{'bytes': bytes});
    } on MissingPluginException {
      throw StateError('تعذر إرسال البيانات إلى الطابعة الحرارية.');
    }
  }

  @override
  Future<void> disconnect() async {
    try {
      await _channel.invokeMethod<void>('disconnect');
    } on MissingPluginException {
      // Ignore when running on non-Android host
    }
  }
}

final class ThermalPrinterService {
  ThermalPrinterService({
    required ThermalPrinterTransport transport,
    ReceiptBitmapRenderer? renderer,
    PrinterSettings initialSettings = const PrinterSettings(),
  })  : _transport = transport,
        _renderer = renderer ?? const ReceiptBitmapRenderer(),
        _settings = initialSettings;

  final ThermalPrinterTransport _transport;
  final ReceiptBitmapRenderer _renderer;
  PrinterSettings _settings;

  PrinterSettings get settings => _settings;

  void updateSettings(PrinterSettings updated) {
    _settings = updated;
  }

  Future<List<BluetoothPrinterDevice>> scanPairedPrinters() =>
      _transport.getPairedDevices();

  Future<Uint8List> buildReceiptEscPosBytes(
    ReceiptData data, {
    ThermalPaperWidth? paperWidth,
  }) async {
    final MonochromeBitmap bitmap = await _renderer.render(
      data,
      paperWidth: paperWidth ?? _settings.paperWidth,
    );
    return EscPosRasterEncoder.encode(bitmap);
  }

  /// Renders [ReceiptData] off-screen into a 1-bit monochrome bitmap and transmits
  /// ESC/POS raster bytes to the configured Bluetooth thermal printer.
  Future<void> printReceipt(ReceiptData data) async {
    final String? address = _settings.selectedDeviceAddress;
    if (address == null || address.isEmpty) {
      throw StateError('يرجى اختيار طابعة حرارية من إعدادات الطابعة أولاً.');
    }

    final Uint8List escPosBytes = await buildReceiptEscPosBytes(data);
    await _transport.connect(address);
    try {
      await _transport.writeBytes(escPosBytes);
    } finally {
      await _transport.disconnect();
    }
  }
}
