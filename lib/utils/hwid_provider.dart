import 'dart:convert';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _loggy = infraLogger('HwidProvider');

/// Provider for managing the unique Hardware ID (HWID) for the application.
/// The HWID is based on Android's ANDROID_ID combined with device model and hardware info.
/// It persists across app launches and app updates (does not include app version).
class HwidProvider {
  HwidProvider._internal();
  static final HwidProvider _instance = HwidProvider._internal();
  factory HwidProvider() => _instance;

  // Preferences key for storing HWID
  static const String _hwidStorageKey = 'hwid';
  // Preferences key for storing whether HWID transmission is enabled
  static const String _hwidEnabledStorageKey = 'hwid_enabled';

  /// Whether HWID transmission is enabled (via user setting)
  Future<bool> get hwidEnabled async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_hwidEnabledStorageKey) ?? true;
  }

  Future<void> setHwidEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hwidEnabledStorageKey, enabled);
    _loggy.debug('HWID transmission ${enabled ? 'enabled' : 'disabled'}');
  }

  /// Gets the cached HWID from shared preferences, or generates a new one if not available.
  /// [androidId] should be provided from the platform channel.
  Future<String> getHwid({
    required String androidId,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    // Try to get cached HWID first
    final cachedHwid = prefs.getString(_hwidStorageKey);
    if (cachedHwid != null && cachedHwid.isNotEmpty) {
      _loggy.debug('Using cached HWID');
      return cachedHwid;
    }

    // Need to generate new HWID
    final model = await _getModel();
    final hardware = await _getHardware();

    _loggy.debug('Device model: $model, hardware: $hardware');

    // Generate HWID = MD5(androidId + model + hardware)
    String hwid;
    if (androidId != 'unknown' && androidId.isNotEmpty && model != null && model.isNotEmpty) {
      final hashInput = '$androidId${model}_${hardware ?? ''}';
      hwid = _computeMd5Hash(hashInput);
      _loggy.debug('Generated HWID from components: $hwid');
    } else {
      // Fallback: use available components
      hwid = _generateFallbackHwid(androidId, model, hardware);
      _loggy.debug('Using fallback HWID: $hwid');
    }

    // Store in preferences for persistence
    await prefs.setString(_hwidStorageKey, hwid);
    _loggy.debug('Stored HWID in preferences');

    return hwid;
  }

  /// Gets device model via device_info_plus
  Future<String> _getModel() async {
    final deviceInfo = DeviceInfoPlugin();
    if (kIsWeb) {
      return 'web';
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      final androidInfo = await deviceInfo.androidInfo;
      return androidInfo.model;
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      final iosInfo = await deviceInfo.iosInfo;
      return iosInfo.model;
    }
    return 'unknown';
  }

  /// Gets hardware info via device_info_plus
  Future<String> _getHardware() async {
    final deviceInfo = DeviceInfoPlugin();
    if (kIsWeb) {
      return 'web';
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      final androidInfo = await deviceInfo.androidInfo;
      return androidInfo.hardware ?? '';
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      final iosInfo = await deviceInfo.iosInfo;
      return iosInfo.physicalHardwareName;
    }
    return 'unknown';
  }

  /// Generates fallback HWID when native identifiers are partially available
  String _generateFallbackHwid(String androidId, String? model, String? hardware) {
    final parts = <String>[];
    if (androidId.isNotEmpty && androidId != 'unknown') parts.add(androidId);
    if (model != null && model.isNotEmpty) parts.add(model);
    if (hardware != null && hardware.isNotEmpty) parts.add(hardware);

    if (parts.isNotEmpty) {
      return _computeMd5Hash(parts.join('_'));
    }
    // Ultimate fallback
    return _computeMd5Hash('hiddify-default');
  }

  /// Computes MD5 hash of the input string
  String _computeMd5Hash(String input) {
    final bytes = utf8.encode(input);
    final digest = md5.convert(bytes);
    return digest.toString();
  }
}
