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
  /// which is the parent login API. Override with
  /// --dart-define=SKILLED_AI_BASE_URL=http://host/bmhm-Teacherweb
  static String get aiBaseUrl {
    const override = String.fromEnvironment('SKILLED_AI_BASE_URL');
    if (override.isNotEmpty) {
      return override.endsWith('/') ? override : '$override/';
    }
    final host = defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : '127.0.0.1';
    return 'http://$host/bmhm-Teacherweb/';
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
