import 'package:flutter/material.dart';
import '../../services/api_client.dart';
import '../../widgets/shell_router.dart';


class WallNewspaperScreen extends StatefulWidget {
  const WallNewspaperScreen({Key? key}) : super(key: key);

  @override
  State<WallNewspaperScreen> createState() => _WallNewspaperScreenState();
}


class _WallNewspaperScreenState extends State<WallNewspaperScreen> {
  bool _isLoading = true;
  List<dynamic> _newspapers = [];

  @override
  void initState() {
    super.initState();
    _fetchWallNewspaperFromBackend();
  }

  Future<void> _fetchWallNewspaperFromBackend() async {
    try {
      // مسیر اجرایی استاندارد API (اصلاح کامنت قدیمی /api/media/magazines/)
      final response = await ApiClient.instance.get('/api/v1/magazines/', auth: true);
      
      if (!mounted) return;

      setState(() {
        if (response is List) {
          _newspapers = response;
        } else if (response is Map && response['results'] is List) {
          _newspapers = response['results'];
        } else {
          _newspapers = [];
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _newspapers = [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ShellRouter.insideShell(context) ? null : AppBar(title: const Text('روزنامه دیواری')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _newspapers.isEmpty
              ? const Center(child: Text('موردی برای نمایش وجود ندارد.'))
              : ListView.builder(
                  itemCount: _newspapers.length,
                  itemBuilder: (context, index) {
                    final item = _newspapers[index];
                    return ListTile(
                      title: Text(item['title']?.toString() ?? 'روزنامه دیواری'),
                    );
                  },
                ),
    );
  }
}
