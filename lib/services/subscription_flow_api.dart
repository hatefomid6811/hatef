import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'api_client.dart';

// The current public request endpoint does not implement paid subscriptions.
// Enable this client only against a deployment implementing docs/subscription-api.md.
class SubscriptionFlowApi {
  const SubscriptionFlowApi();

  static const _enabled = bool.fromEnvironment('SUBSCRIPTION_API_ENABLED');
  static const _storage = FlutterSecureStorage();
  static const _pendingKey = 'subscription_pending_v1';
  static const _gatewayHosts = String.fromEnvironment(
    'SUBSCRIPTION_GATEWAY_HOSTS',
  );

  Future<Map<String, dynamic>> contractDocuments() =>
      _get('/api/v1/subscription-contract/');

  Future<Map<String, dynamic>> call(
    String action, [
    Map<String, dynamic>? body,
  ]) async {
    if (!_enabled) throw const SubscriptionUnavailable();
    return _get('/api/v1/school-subscriptions/$action/', body);
  }

  Future<Map<String, dynamic>> _get(
    String path, [Map<String, dynamic>? body]
  ) async {
    final base = Uri.parse(ApiClient.baseUrl);
    if (!base.isScheme('https') ||
        base.host.isEmpty ||
        base.userInfo.isNotEmpty) {
      throw const SubscriptionUnavailable();
    }
    final response = await _send(base.resolve(path), body)
        .timeout(ApiClient.requestTimeout);
    if (response.statusCode != 200) throw const FormatException();
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! Map<String, dynamic>) throw const FormatException();
    return data;
  }

  Future<http.Response> _send(Uri url, Map<String, dynamic>? body) async {
    final client = http.Client();
    try {
      final request = http.Request(body == null ? 'GET' : 'POST', url)
        ..followRedirects = false
        ..headers['Accept'] = 'application/json';
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      return await http.Response.fromStream(await client.send(request));
    } finally {
      client.close();
    }
  }

  Uri? allowedGateway(String value) {
    final url = Uri.tryParse(value);
    final hosts = _gatewayHosts
        .split(',')
        .map((host) => host.trim().toLowerCase());
    return url != null &&
            url.isScheme('https') &&
            url.port == 443 &&
            url.userInfo.isEmpty &&
            url.host.isNotEmpty &&
            hosts.contains(url.host)
        ? url
        : null;
  }

  Future<String?> pendingReceipt() => _storage.read(key: _pendingKey);
  Future<void> saveReceipt(String receipt) =>
      _storage.write(key: _pendingKey, value: receipt);
  Future<void> clearReceipt() => _storage.delete(key: _pendingKey);
}

class SubscriptionUnavailable implements Exception {
  const SubscriptionUnavailable();
}

String subscriptionDigits(String text) {
  const fa = '۰۱۲۳۴۵۶۷۸۹';
  const ar = '٠١٢٣٤٥٦٧٨٩';
  return text.replaceAllMapped(RegExp('[۰-۹٠-٩]'), (match) {
    final char = match[0]!;
    final index = fa.indexOf(char);
    return (index < 0 ? ar.indexOf(char) : index).toString();
  });
}

String? subscriptionMobile(String text) {
  var value = subscriptionDigits(text).replaceAll(RegExp(r'[\s-]'), '');
  if (value.startsWith('+98')) value = '0${value.substring(3)}';
  if (value.startsWith('0098')) value = '0${value.substring(4)}';
  return RegExp(r'^09[0-9]{9}$').hasMatch(value) ? value : null;
}

bool isSubscriptionNationalId(String text) =>
    RegExp(r'^[0-9]{10}$').hasMatch(subscriptionDigits(text.trim()));
