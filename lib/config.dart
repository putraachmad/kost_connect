import 'package:flutter/foundation.dart';

class Config {
  static const String _originOverride = String.fromEnvironment('KOST_API_ORIGIN');

  static String get origin {
    if (_originOverride.isNotEmpty) return _originOverride;
    if (kIsWeb || defaultTargetPlatform == TargetPlatform.windows) {
      return 'http://127.0.0.1:8000';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  static String get baseUrl => '$origin/api';
}
