import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'api_client.dart';

/// سرویس پایش اتصال شبکه.
/// برای سازگاری با نسخه‌های مختلف connectivity_plus، رویداد تغییر وضعیت
/// به صورت dynamic دریافت و نرمال‌سازی می‌شود (تک‌مقداری یا لیستی).
class NetworkConnectivityService {
  static final NetworkConnectivityService _instance =
      NetworkConnectivityService._internal();
  factory NetworkConnectivityService() => _instance;
  NetworkConnectivityService._internal();

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<dynamic>? _subscription;

  final ValueNotifier<bool> isOnline = ValueNotifier<bool>(true);

  bool _isUsable(Object? event) {
    final List<dynamic> items = event is List ? event : <dynamic>[event];
    return items.any((item) =>
        item == ConnectivityResult.mobile ||
        item == ConnectivityResult.wifi ||
        item == ConnectivityResult.ethernet);
  }

  void initialize() {
    _subscription?.cancel();
    _subscription = _connectivity.onConnectivityChanged.listen((dynamic event) async {
      if (!_isUsable(event)) {
        isOnline.value = false;
      } else {
        isOnline.value = await checkRealInternetAccess();
      }
    });
  }

  Future<bool> checkRealInternetAccess() async {
    try {
      final response = await http
          .get(Uri.parse('${ApiClient.instance.baseUrl}/healthz'))
          .timeout(const Duration(seconds: 4));
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  void dispose() {
    _subscription?.cancel();
  }
}
