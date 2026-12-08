import 'package:flutter/material.dart';
import '../modules/announcements/announcements_screen.dart';
import '../services/api_client.dart';

class AnnouncementsTabScreen extends StatelessWidget {
  final ApiClientInstance apiClient;

  const AnnouncementsTabScreen({Key? key, required this.apiClient}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AnnouncementsScreen(apiClient: apiClient);
  }
}
