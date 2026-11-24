import 'package:flutter/services.dart';

final class SimSlotInfo {
  const SimSlotInfo({
    required this.slotIndex,
    required this.subscriptionId,
    required this.carrierName,
  });

  final int slotIndex;
  final int subscriptionId;
  final String carrierName;

  String get badgeLabel => 'SIM ${slotIndex + 1}';
}

sealed class SmsSendOutcome {
  const SmsSendOutcome();
}

final class SmsSendSucceeded extends SmsSendOutcome {
  const SmsSendSucceeded();
}

final class SmsSendFailed extends SmsSendOutcome {
  const SmsSendFailed(this.arabicError);

  final String arabicError;
}

abstract interface class SmsSenderTransport {
  Future<bool> ensurePermissions();

  Future<List<SimSlotInfo>> getActiveSimSlots();

  Future<SmsSendOutcome> sendSms({
    required String phone,
    required String body,
    int? subscriptionId,
  });
}

final class MethodChannelSmsTransport implements SmsSenderTransport {
  const MethodChannelSmsTransport([
    MethodChannel channel = const MethodChannel('com.powerstation/sms_gateway'),
  ]) : _channel = channel;

  final MethodChannel _channel;

  @override
  Future<bool> ensurePermissions() async {
    try {
      final bool? granted = await _channel.invokeMethod<bool>('ensurePermissions');
      return granted ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<List<SimSlotInfo>> getActiveSimSlots() async {
    try {
      final List<Object?>? rawList =
          await _channel.invokeMethod<List<Object?>>('getActiveSimSlots');
      if (rawList == null) {
        return const <SimSlotInfo>[];
      }

      final List<SimSlotInfo> slots = <SimSlotInfo>[];
      for (final Object? item in rawList) {
        if (item is Map<Object?, Object?>) {
          final Object? rawSlot = item['slotIndex'];
          final Object? rawSubId = item['subscriptionId'];
          final String carrier = (item['carrierName'] as String?) ?? 'شريحة اتصال';
          slots.add(
            SimSlotInfo(
              slotIndex: rawSlot is int ? rawSlot : 0,
              subscriptionId: rawSubId is int ? rawSubId : -1,
              carrierName: carrier,
            ),
          );
        }
      }
      return slots;
    } on PlatformException {
      return const <SimSlotInfo>[];
    } on MissingPluginException {
      return const <SimSlotInfo>[];
    }
  }

  @override
  Future<SmsSendOutcome> sendSms({
    required String phone,
    required String body,
    int? subscriptionId,
  }) async {
    try {
      final Map<Object?, Object?>? result =
          await _channel.invokeMethod<Map<Object?, Object?>>(
        'sendSms',
        <String, Object?>{
          'phone': phone,
          'body': body,
          'subscriptionId': subscriptionId,
        },
      );

      if (result != null && result['sent'] == true) {
        return const SmsSendSucceeded();
      }
      final String err =
          (result?['error'] as String?) ?? 'تعذر إرسال الرسالة عبر الشريحة.';
      return SmsSendFailed(err);
    } on PlatformException catch (ex) {
      return SmsSendFailed(ex.message ?? 'فشل إرسال الرسالة عبر نظام أندرويد.');
    } on MissingPluginException {
      return const SmsSendFailed('خدمة إرسال SMS متوفرة على أجهزة أندرويد فقط.');
    }
  }
}
