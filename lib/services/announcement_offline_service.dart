import '../data/repositories/offline_repository.dart';

class AnnouncementOfflineService {
  static final OfflineRepository _repo = OfflineRepository();

  static Future<List<Map<String, dynamic>>> getAnnouncements(String tenantId) {
    return _repo.getEntities(
      tenantId: tenantId,
      entityType: 'announcement',
      endpoint: '/api/v1/announcements/',
    );
  }
}
