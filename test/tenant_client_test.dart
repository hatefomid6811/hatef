import "dart:convert";

import "package:flutter_test/flutter_test.dart";
import "package:http/http.dart" as http;
import "package:hatef_mobile/services/api_client.dart";

class RecordingClient extends http.BaseClient {
  final List<http.BaseRequest> requests = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode('{"ok":true}')),
      200,
      request: request,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test("sends configured tenant ID and uses runtime tenant updates", () async {
    final transport = RecordingClient();
    ApiClient.setHttpClientForTesting(transport);
    final client = ApiClient(
      baseUrl: "https://api.example.test/",
      tenantId: "school-north",
    );

    expect(ApiClient.tenantId, "school-north");
    await client.get("/api/v1/tenant/ticker/", auth: false);
    expect(transport.requests.last.headers["X-Tenant-ID"], "school-north");
    expect(transport.requests.last.url.toString(),
        "https://api.example.test/api/v1/tenant/ticker/");

    await ApiClient.setTenantId("PP123456", persist: false);
    expect(ApiClient.tenantId, "PP123456");
    await client.get("/api/v1/tenant/ticker/", auth: false);
    expect(transport.requests.last.headers["X-Tenant-ID"], "PP123456");
  });

  test("uses a non-empty fallback tenant when configured tenant is blank", () async {
    await ApiClient.setTenantId("  ", persist: false);
    expect(ApiClient.tenantId, isNotEmpty);
  });
}
