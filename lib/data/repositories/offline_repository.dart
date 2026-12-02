import 'dart:convert';
import '../local/app_database.dart';
import '../../services/api_client.dart';
import '../../services/connectivity_service.dart';

class OfflineRepository {
  final AppDatabase _db = AppDatabase();
  final NetworkConnectivityService _connectivity = NetworkConnectivityService();

  Future<dynamic> getCachedOrNetworkData({
    required String tenantId,
    required String entityType,
    required String endpoint,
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
        return response;
      } catch (_) {
        return _readCache(endpoint, tenantId, entityType);
      }
    }
    return _readCache(endpoint, tenantId, entityType);
  }

  Future<List<Map<String, dynamic>>> getEntities({
    required String tenantId,
    required String entityType,
    required String endpoint,
    bool forceRefresh = false,
  }) async {
    final response = await getCachedOrNetworkData(
      tenantId: tenantId,
      entityType: entityType,
      endpoint: endpoint,
      forceRefresh: forceRefresh,
    );
    final dynamic records = response is Map && response.containsKey('results')
        ? response['results']
        : response;
    if (records is! List) {
      throw FormatException('پاسخ اعلان‌ها آرایه نیست.');
    }
    return records.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<dynamic> _readCache(String endpoint, String tenantId, String entityType) async {
    final cached = await _db.getCache(endpoint, tenantId, entityType);
    if (cached == null) {
      throw Exception('داده‌ای در کش محلی موجود نیست و دستگاه آفلاین است.');
    }
    return jsonDecode(cached.payload);
  }
}
