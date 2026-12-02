import "api_client.dart";

/// Reads the active advertising tariff matrix from the backend.
/// API response shape: {"results": [{scope, placement, duration_days, price_toman}]}.
class AdService {
  AdService(this.api);
  final ApiClient api;

  Future<List<AdTariff>> fetchTariffs() async {
    final data = await ApiClient.instance.get("/api/v1/ads/tariffs/", auth: false);
    final rows = data is Map ? data["results"] : data;
    if (rows is! List) return const [];
    return rows.whereType<Map>().map((row) => AdTariff.fromJson(Map<String, dynamic>.from(row))).toList();
  }

  /// Create a public ad placement request on the backend.
  Future<dynamic> createSubmission(Map<String, dynamic> data) =>
      ApiClient.instance.post("/api/v1/ads/requests/", data, auth: false);
}

class AdTariff {
  const AdTariff({required this.scope, required this.placement, required this.durationDays, required this.priceToman});
  final String scope;
  final String placement;
  final int durationDays;
  final int priceToman;

  factory AdTariff.fromJson(Map<String, dynamic> json) => AdTariff(
    scope: (json["scope"] ?? "").toString(),
    placement: (json["placement"] ?? "").toString(),
    durationDays: int.tryParse((json["duration_days"] ?? "0").toString()) ?? 0,
    priceToman: int.tryParse((json["price_toman"] ?? "0").toString()) ?? 0,
  );

  'String get scopeLabel => switch (scope) { "NATIONAL" => "سراسری", "PROVINCE" => "استانی", "CITY" => "شهری", _ => scope };',  'String get placementLabel => switch (placement) { "HOME_SLIDER" => "اسلایدر صفحه اصلی", "ANNOUNCEMENTS" => "اعلان‌ها", "BETWEEN_MODULES" => "بین ماژول‌ها", _ => placement };',}
