import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../data/local/app_database.dart';
import '../services/api_client.dart';
import '../services/connectivity_service.dart';

class NetworkBoundService<T> {
  final AppDatabase _db = AppDatabase();
  final NetworkConnectivityService _connectivity = NetworkConnectivityService();

  Future<T> get({
    required String endpoint,
    required String tenantId,
    required String entityType,
    required T Function(dynamic json) parseJson,
    bool forceRefresh = false,
  }) async {
    final isOnline = _connectivity.isOnline.value;

    if (isOnline || forceRefresh) {
      try {
        final response = await ApiClient.instance.get(endpoint);
        await _db.saveCache(
          id: endpoint,
          tenantId: tenantId,
          entityType: entityType,
          payload: jsonEncode(response),
        );
        return parseJson(response);
      } catch (e) {
        debugPrint('NetworkBoundService: خطا در دریافت آنلاین ($endpoint)، تلاش برای خواندن از کش محلی...');
        return _fetchFromLocal(endpoint, tenantId, entityType, parseJson);
      }
    } else {
      return _fetchFromLocal(endpoint, tenantId, entityType, parseJson);
    }
  }

  Future<T> _fetchFromLocal(
    String endpoint,
    String tenantId,
    String entityType,
    T Function(dynamic json) parseJson,
  ) async {
    final cached = await _db.getCache(endpoint, tenantId, entityType);
    if (cached != null) {
      final decoded = jsonDecode(cached.payload);
      return parseJson(decoded);
    } else {
      throw Exception('داده‌ای در کش محلی موجود نیست و دستگاه آفلاین است.');
    }
  }
}
