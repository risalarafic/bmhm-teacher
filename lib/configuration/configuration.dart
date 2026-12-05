import 'dart:io';

import 'package:flutter/foundation.dart';

enum Environment { dev, qa, uat, production }

Environment env = Environment.uat;

class AppConfig {
  AppConfig._();

  static String get baseUrl {
    switch (env) {
      case Environment.dev:
        return 'https://bmhm-qa.org/backend_parent/api/';
      case Environment.qa:
        return 'https://bmhm-qa.org/backend_parent/api/';
      case Environment.uat:
        return 'https://bmhm-qa.org/backend_parent/api/';
      case Environment.production:
        return 'https://bmhm-qa.org/backend_parent/api/';
    }
  }

  static String get filesBaseUrl => 'https://admin.bmhm-qa.org/';

  /// Teacher web that serves api/ai-chat.php. This is separate from [baseUrl],
  /// which is the parent login API.
  ///
  /// A physical phone uses the LAN host, because 10.0.2.2 only exists inside
  /// the Android emulator. Override with
  /// --dart-define=SKILLED_AI_BASE_URL=http://host/bmhm-Teacherweb
  static const deviceAiBaseUrl = 'http://192.168.100.92/bmhm-Teacherweb/';

  static String get aiBaseUrl {
    const override = String.fromEnvironment('SKILLED_AI_BASE_URL');
    if (override.isNotEmpty) {
      return override.endsWith('/') ? override : '$override/';
    }
    if (_isPhysicalDevice) return deviceAiBaseUrl;
    final host = defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : '127.0.0.1';
    return 'http://$host/bmhm-Teacherweb/';
  }

  static bool get _isPhysicalDevice {
    if (kIsWeb) return false;
    if (Platform.isIOS) {
      return !Platform.environment.containsKey('SIMULATOR_DEVICE_NAME');
    }
    if (!Platform.isAndroid) return false;
    const emulatorPaths = [
      '/dev/qemu_pipe',
      '/dev/goldfish_pipe',
      '/dev/socket/qemud',
    ];
    if (emulatorPaths.any((path) => File(path).existsSync())) return false;
    try {
      final cpu = File('/proc/cpuinfo').readAsStringSync().toLowerCase();
      if (cpu.contains('goldfish') || cpu.contains('ranchu')) return false;
    } catch (_) {}
    return true;
  }

  static String get appToken {
    switch (env) {
      case Environment.dev:
        return '';
      case Environment.qa:
        return '';
      case Environment.uat:
        return '';
      case Environment.production:
        return '';
    }
  }
}
