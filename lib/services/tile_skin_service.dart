import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_client.dart';

class TileSkinModel {
  final String moduleKey;
  final String styleCode;
  final String? customIconUrl;

  TileSkinModel({required this.moduleKey, required this.styleCode, this.customIconUrl});

  factory TileSkinModel.fromJson(Map<String, dynamic> json) {
    return TileSkinModel(
      moduleKey: json['module_key'] ?? '',
      styleCode: json['style_code'] ?? 'modern_flat',
      customIconUrl: json['custom_icon_url'],
    );
  }
}

class TileSkinService {
  static Future<List<TileSkinModel>> fetchSchoolTileSkins() async {
    final response = await http.get(Uri.parse('${ApiClient.instance.baseUrl}/api/tenants/tile-skins/'));
    if (response.statusCode == 200) {
      final List data = json.decode(utf8.decode(response.bodyBytes));
      return data.map((e) => TileSkinModel.fromJson(e)).toList();
    } else {
      throw Exception('خطا در دریافت اسکین کاشی‌ها');
    }
  }

  static Future<void> updateTileSkin(String moduleKey, String styleCode, String? customIconUrl) async {
    await http.post(
      Uri.parse('${ApiClient.instance.baseUrl}/api/tenants/tile-skins/update/'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'module_key': moduleKey,
        'style_code': styleCode,
        'custom_icon_url': customIconUrl,
      }),
    );
  }
}
