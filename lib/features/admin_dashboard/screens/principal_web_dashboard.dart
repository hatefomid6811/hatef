import 'package:flutter/material.dart';
import '../../../services/tile_skin_service.dart';
import '../../../widgets/shell_router.dart';

class PrincipalWebDashboard extends StatefulWidget {
  final String initialTab;
  const PrincipalWebDashboard({Key? key, this.initialTab = 'dashboard'}) : super(key: key);

  @override
  State<PrincipalWebDashboard> createState() => _PrincipalWebDashboardState();
}

class _PrincipalWebDashboardState extends State<PrincipalWebDashboard> {
  bool _isLoading = false;
  List<TileSkinModel> _tileSkins = [];

  @override
  void initState() {
    super.initState();
    _loadTileSkins();
  }

  Future<void> _loadTileSkins() async {
    setState(() => _isLoading = true);
    try {
      final skins = await TileSkinService.fetchSchoolTileSkins();
      if (!mounted) return;
      setState(() => _tileSkins = skins);
    } catch (e) {
      debugPrint('Error loading tile skins: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ShellRouter.insideShell(context) ? null : AppBar(
        title: const Text('میز کار مدیر و تنظیمات اسکین کاشی‌ها'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                const Text(
                  'مدیریت ظاهر و آیکون‌های ۱۳ کاشی اصلی اپلیکیشن',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                ..._tileSkins.map((skin) => Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: const Icon(Icons.grid_view, color: Colors.blue),
                        title: Text('ماژول: ${skin.moduleKey}'),
                        subtitle: Text('استایل فعلی: ${skin.styleCode}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit, color: Colors.orange),
                          onPressed: () {},
                        ),
                      ),
                    )),
              ],
            ),
    );
  }
}
