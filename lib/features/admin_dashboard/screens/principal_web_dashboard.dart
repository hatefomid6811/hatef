import 'package:flutter/material.dart';
import '../../../services/tile_skin_store.dart';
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
                _buildSetBank(),
                const SizedBox(height: 16),
                ..._tileSkins.map((skin) => Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: const Icon(Icons.grid_view, color: Colors.blue),
                        title: Text('ماژول: ${skin.moduleKey}'),
                        subtitle: Text('استایل فعلی: ${skin.styleCode}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit, color: Colors.orange),
                          onPressed: () => _openSetPicker(),
                        ),
                      ),
                    )),
              ],
            ),
    );
  }

  Widget _buildSetBank() {
    return ValueListenableBuilder<String>(
      valueListenable: TileSkinStore.current,
      builder: (BuildContext context, String currentId, Widget? _) {
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: TileSkinStore.sets.map((TileIconSet set) {
            final bool selected = set.id == currentId;
            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async {
                await TileSkinStore.select(set.id);
                if (mounted) setState(() {});
              },
              child: Container(
                width: 104,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: selected ? const Color(0xFFEEF2FF) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected ? const Color(0xFF4F46E5) : const Color(0xFFE2E8F0),
                    width: selected ? 2 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    Image.asset(
                      '${set.base}/education.png',
                      width: 44,
                      height: 44,
                      fit: BoxFit.contain,
                      errorBuilder: (BuildContext c, Object e, StackTrace? s) =>
                          const Icon(Icons.grid_view, size: 40, color: Colors.blueGrey),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      set.name,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                        color: selected ? const Color(0xFF4F46E5) : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  void _openSetPicker() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext ctx) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'انتخاب گروه آیکون کاشی‌ها',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                _buildSetBank(),
              ],
            ),
          ),
        );
      },
    );
  }
}
