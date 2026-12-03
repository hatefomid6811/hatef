import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../data/local/app_database.dart';
import 'api_client.dart';
import 'connectivity_service.dart';

class SyncEngineService {
  static final SyncEngineService _instance = SyncEngineService._internal();
  factory SyncEngineService() => _instance;
  SyncEngineService._internal();

  final NetworkConnectivityService _connectivity = NetworkConnectivityService();
  final AppDatabase _db = AppDatabase();
  bool _isSyncing = false;
  VoidCallback? _listener;

  void initialize() {
    if (_listener != null) {
      _connectivity.isOnline.removeListener(_listener!);
    }
    
    _listener = () {
      if (_connectivity.isOnline.value && !_isSyncing) {
        processPendingMutations();
      }
    };
    
    _connectivity.isOnline.addListener(_listener!);
  }

  Future<void> processPendingMutations() async {
    if (_isSyncing) return;
    _isSyncing = true;

    try {
      debugPrint('SyncEngine: شروع همگام‌سازی صف عملیات آفلاین...');
      final pendingList = await _db.getPendingMutations();

      for (final item in pendingList) {
        if (!_connectivity.isOnline.value) break;

        await _db.updateMutationStatus(item.id, 'SYNCING');

        try {
          final Map<String, dynamic> payload = jsonDecode(item.payload);
          
          final response = await ApiClient.instance.requestWithIdempotency(
            endpoint: item.endpoint,
            method: item.httpMethod,
            data: payload,
            idempotencyKey: item.idempotencyKey,
          );

          if (response != null && response is Map && response.containsKey('error')) {
            throw Exception(response['error']);
          }

          await _db.removeMutation(item.id);
          debugPrint('SyncEngine: عملیات با شناسه ${item.id} با موفقیت همگام شد.');
        } catch (e) {
          final newRetryCount = item.retryCount + 1;
          debugPrint('SyncEngine: خطا در ارسال تغییرات (${item.id}): $e');
          
          if (newRetryCount >= 5) {
            await _db.updateMutationStatus(item.id, 'FAILED', incrementRetry: newRetryCount);
          } else {
            await _db.updateMutationStatus(item.id, 'PENDING', incrementRetry: newRetryCount);
          }
        }
      }
    } catch (globalError) {
      debugPrint('SyncEngine: خطای کلی در چرخه همگام‌سازی: $globalError');
    } finally {
      _isSyncing = false;
    }
  }

  void dispose() {
    if (_listener != null) {
      _connectivity.isOnline.removeListener(_listener!);
    }
  }
}
