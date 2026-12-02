import 'dart:convert';
import 'package:uuid/uuid.dart';
import '../local/app_database.dart';
import '../../services/api_client.dart';
import '../../services/connectivity_service.dart';

class MutationQueueRepository {
  final AppDatabase _db = AppDatabase();
  final NetworkConnectivityService _connectivity = NetworkConnectivityService();
  static const Uuid _uuid = Uuid();

  Future<dynamic> mutate({
    required String tenantId,
    required String userId,
    required String entityType,
    String? entityId,
    required String endpoint,
    required String httpMethod,
    required Map<String, dynamic> payload,
    int baseRevision = 1,
  }) async {
    final isOnline = _connectivity.isOnline.value;
    final idempotencyKey = _uuid.v4();

    if (_isForbiddenOfflineEndpoint(endpoint)) {
      throw Exception('این عملیات حساس به صورت آفلاین پشتیبانی نمی‌شود.');
    }

    final methodUpper = httpMethod.toUpperCase();

    if (isOnline) {
      try {
        return await ApiClient.instance.requestWithIdempotency(
          endpoint: endpoint,
          method: methodUpper,
          data: payload,
          idempotencyKey: idempotencyKey,
        );
      } catch (e) {
        return await _enqueueLocally(
          tenantId: tenantId,
          userId: userId,
          entityType: entityType,
          entityId: entityId,
          endpoint: endpoint,
          httpMethod: methodUpper,
          payload: payload,
          idempotencyKey: idempotencyKey,
          baseRevision: baseRevision,
        );
      }
    } else {
      return await _enqueueLocally(
        tenantId: tenantId,
        userId: userId,
        entityType: entityType,
        entityId: entityId,
        endpoint: endpoint,
        httpMethod: methodUpper,
        payload: payload,
        idempotencyKey: idempotencyKey,
        baseRevision: baseRevision,
      );
    }
  }

  bool _isForbiddenOfflineEndpoint(String endpoint) {
    final forbidden = ['payment', 'subscription', 'otp', 'auth/token', 'skyroom'];
    return forbidden.any((item) => endpoint.toLowerCase().contains(item));
  }

  Future<Map<String, dynamic>> _enqueueLocally({
    required String tenantId,
    required String userId,
    required String entityType,
    String? entityId,
    required String endpoint,
    required String httpMethod,
    required Map<String, dynamic> payload,
    required String idempotencyKey,
    required int baseRevision,
  }) async {
    final mutationId = _uuid.v4();

    String opType = 'UPDATE';
    if (httpMethod == 'POST') {
      opType = 'CREATE';
    } else if (httpMethod == 'DELETE') {
      opType = 'DELETE';
    }

    await _db.enqueueMutation(
      id: mutationId,
      tenantId: tenantId,
      userId: userId,
      operationType: opType,
      entityType: entityType,
      entityId: entityId,
      endpoint: endpoint,
      httpMethod: httpMethod,
      payload: jsonEncode(payload),
      idempotencyKey: idempotencyKey,
      baseRevision: baseRevision,
    );

    return {
      'queued': true,
      'mutation_id': mutationId,
      'idempotency_key': idempotencyKey,
      'message': 'درخواست در صف آفلاین ذخیره شد و به محض اتصال ارسال خواهد شد.'
    };
  }
}
