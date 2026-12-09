import 'package:flutter/services.dart';

/// Native Android bridge for foreground & background call log syncing.
class CallSyncBridge {
  static const MethodChannel _channel = MethodChannel('com.crm.calllog/sync');

  /// Fetches recent call logs directly from the Android device.
  static Future<List<Map<String, dynamic>>> getDeviceCallLogs({int limit = 50}) async {
    final result = await _channel.invokeMethod<List<dynamic>>(
      'getDeviceCallLogs',
      {'limit': limit},
    );
    if (result == null) return [];
    return result.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  /// Fetches contacts directly from the Android device.
  static Future<List<Map<String, dynamic>>> getDeviceContacts({int limit = 500}) async {
    final result = await _channel.invokeMethod<List<dynamic>>(
      'getDeviceContacts',
      {'limit': limit},
    );
    if (result == null) return [];
    return result.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  /// Starts the persistent Android Foreground Service for background call sync.
  static Future<bool> startBackgroundService() async {
    final ok = await _channel.invokeMethod<bool>('startBackgroundService');
    return ok ?? false;
  }

  /// Stops the Android Foreground Service.
  static Future<bool> stopBackgroundService() async {
    final ok = await _channel.invokeMethod<bool>('stopBackgroundService');
    return ok ?? false;
  }

  /// Triggers an immediate background sync via the native service.
  static Future<bool> syncNowInBackground() async {
    final ok = await _channel.invokeMethod<bool>('syncNow');
    return ok ?? false;
  }

  /// Opens the Android phone dialer with the parlour's contact number.
  static Future<void> dialPhone(String phone) async {
    await _channel.invokeMethod('dialPhone', {'phone': phone});
  }

  /// Opens the Android SMS app pre-filled with the appointment message.
  static Future<void> sendSms(String phone, String message) async {
    await _channel.invokeMethod('sendSms', {'phone': phone, 'message': message});
  }

  /// Gets the device's current GPS coordinates and area label.
  static Future<Map<String, dynamic>?> getCurrentLocation() async {
    final result = await _channel.invokeMethod<Map<dynamic, dynamic>>('getCurrentLocation');
    if (result == null) return null;
    return Map<String, dynamic>.from(result);
  }
}
