import '../services/api_client.dart';

/// Sends onboarding registration to the backend's configured public endpoint.
class SchoolOnboardingApi {
  Future<Map<String, dynamic>> registerOnboarding(
    Map<String, dynamic> data,
  ) async {
    final payload = Map<String, dynamic>.from(data);
    final selectedRole = payload['role'];

    // The form uses a single "staff" choice; the backend accepts a concrete
    // staff role (teacher, vp, principal, etc.) in role/staff_role.
    if (selectedRole == 'staff') {
      final staffRole = payload['staff_role'];
      if (staffRole is! String || staffRole.trim().isEmpty) {
        throw ArgumentError('A concrete staff_role is required.');
      }
      payload['role'] = staffRole.trim().toLowerCase();
      payload['staff_role'] = staffRole.trim().toLowerCase();
    }

    final result = await ApiClient.instance.post(
      '/api/v1/onboarding/register/',
      payload,
      auth: false,
    );
    if (result is! Map) {
      throw const FormatException('Unexpected onboarding response.');
    }
    return Map<String, dynamic>.from(result);
  }
}
