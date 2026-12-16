import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../services/api_client.dart';

class DigitalMagazineScreen extends StatefulWidget {
  const DigitalMagazineScreen({Key? key}) : super(key: key);

  @override
  State<DigitalMagazineScreen> createState() => _DigitalMagazineScreenState();
}

class _DigitalMagazineScreenState extends State<DigitalMagazineScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _latestMagazine;
  int _currentPageIndex = 0;
  bool _isSaved = false;

  @override
  void initState() {
    super.initState();
    _fetchLatestMagazine();
  }

  Future<void> _fetchLatestMagazine() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final apiClient = Provider.of<ApiClient>(context, listen: false);
      final response = await apiClient.get('/api/media/magazines/latest/');
      if (response != null && response is Map<String, dynamic>) {
        setState(() {
          _latestMagazine = response;
          _isLoading = false;
        });
      } else {
        setState(() {
          _latestMagazine = null;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'در حال حاضر نشریه‌ای برای نمایش وجود ندارد.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<dynamic> rawPages = _latestMagazine?['pages'] ?? _latestMagazine?['image_pages'] ?? [];
    final List<String> pages = rawPages.isEmpty
        ? ['assets/images/magazine_placeholder.webp']
        : rawPages.map((p) => p.toString()).toList();

    final String magazineTitle = _latestMagazine?['title'] ?? 'نشریه دیجیتال';
    final String editorialStaff = _latestMagazine?['editorial_staff'] ?? 'عوامل تهیه و تنظیم: واحد رسانه مدرسه';
    final int issueNumber = _latestMagazine?['issue_number'] ?? 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Container(
                      height: 72,
                      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16.0),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.menu_book, color: Color(0xFF1E3A8A), size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  magazineTitle,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1E3A8A),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.edit_note, color: Colors.grey, size: 14),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  editorialStaff,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.3), width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.photo_library_outlined, color: Color(0xFF2563EB), size: 24),
                        const SizedBox(height: 2),
                        Text(
                          '$issueNumber شماره',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E3A8A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(12.0),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12.0),
                      child: _isLoading
                          ? const SizedBox(
                              height: 350,
                              child: Center(child: CircularProgressIndicator()),
                            )
                          : pages[_currentPageIndex].startsWith('http')
                              ? Image.network(
                                  pages[_currentPageIndex],
                                  height: 360,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) => Image.asset(
                                    'assets/images/magazine_placeholder.webp',
                                    height: 360,
                                    fit: BoxFit.contain,
                                  ),
                                )
                              : Image.asset(
                                  pages[_currentPageIndex],
                                  height: 360,
                                  fit: BoxFit.contain,
                                ),
                    ),
                    if (_currentPageIndex > 0)
                      Positioned(
                        right: 8,
                        child: CircleAvatar(
                          backgroundColor: Colors.white.withOpacity(0.85),
                          child: IconButton(
                            icon: const Icon(Icons.arrow_forward_ios, size: 18, color: Color(0xFF1E3A8A)),
                            onPressed: () {
                              setState(() {
                                if (_currentPageIndex > 0) _currentPageIndex--;
                              });
                            },
                          ),
                        ),
                      ),
                    if (_currentPageIndex < pages.length - 1)
                      Positioned(
                        left: 8,
                        child: CircleAvatar(
                          backgroundColor: Colors.white.withOpacity(0.85),
                          child: IconButton(
                            icon: const Icon(Icons.arrow_back_ios, size: 18, color: Color(0xFF1E3A8A)),
                            onPressed: () {
                              setState(() {
                                if (_currentPageIndex < pages.length - 1) _currentPageIndex++;
                              });
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  pages.length,
                  (index) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4.0),
                    width: _currentPageIndex == index ? 16.0 : 8.0,
                    height: 8.0,
                    decoration: BoxDecoration(
                      color: _currentPageIndex == index ? const Color(0xFF2563EB) : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(4.0),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          _isSaved = !_isSaved;
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(_isSaved ? 'نشریه با موفقیت ذخیره شد.' : 'نشریه از حالت ذخیره خارج شد.'),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      icon: Icon(
                        _isSaved ? Icons.bookmark : Icons.bookmark_border,
                        color: Colors.white,
                      ),
                      label: Text(
                        _isSaved ? 'ذخیره شد' : 'ذخیره',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('فهرست مطالب'),
                            content: SizedBox(
                              width: double.maxFinite,
                              child: ListView.builder(
                                shrinkWrap: true,
                                itemCount: pages.length,
                                itemBuilder: (context, index) {
                                  return ListTile(
                                    leading: const Icon(Icons.bookmark_outline, color: Color(0xFF2563EB)),
                                    title: Text('صفحه ${index + 1}'),
                                    onTap: () {
                                      setState(() {
                                        _currentPageIndex = index;
                                      });
                                      Navigator.pop(context);
                                    },
                                  );
                                },
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('بستن'),
                              ),
                            ],
                          ),
                        );
                      },
                      icon: const Icon(Icons.list_alt, color: Color(0xFF1E3A8A)),
                      label: const Text(
                        'فهرست مطالب',
                        style: TextStyle(color: Color(0xFF1E3A8A), fontWeight: FontWeight.bold),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFF2563EB)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
