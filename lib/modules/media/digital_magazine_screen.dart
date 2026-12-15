import 'package:flutter/material.dart';
import '../../widgets/app_header.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/ticker.dart';
import '../../services/api_client.dart';

class DigitalMagazineIssue {
  final int id;
  final String title;
  final String publishDate;
  final String coverImageUrl;
  final List<String> pageImages;
  final List<String> tableOfContents;

  DigitalMagazineIssue({
    required this.id,
    required this.title,
    required this.publishDate,
    required this.coverImageUrl,
    required this.pageImages,
    required this.tableOfContents,
  });

  factory DigitalMagazineIssue.fromJson(Map<String, dynamic> json) {
    var rawPages = json['page_images'] as List? ?? [];
    var rawToc = json['table_of_contents'] as List? ?? [];
    return DigitalMagazineIssue(
      id: json['id'] ?? 1,
      title: json['title'] ?? 'نشریه الکترونیکی هاتف',
      publishDate: json['publish_date'] ?? '۱۴۰۵',
      coverImageUrl: json['cover_image_url'] ?? '',
      pageImages: rawPages.map((e) => e.toString()).toList(),
      tableOfContents: rawToc.map((e) => e.toString()).toList(),
    );
  }
}

class DigitalMagazineScreen extends StatefulWidget {
  const DigitalMagazineScreen({super.key});

  @override
  State<DigitalMagazineScreen> createState() => _DigitalMagazineScreenState();
}

class _DigitalMagazineScreenState extends State<DigitalMagazineScreen> {
  int _currentIndex = 2;
  bool _isLoading = true;
  String? _errorMessage;
  List<DigitalMagazineIssue> _issues = [];
  DigitalMagazineIssue? _selectedIssue;
  int _currentPageIndex = 0;
  bool _isBookmarked = false;
  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    _fetchIssues();
  }

  Future<void> _fetchIssues() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      final response = await ApiClient.get('/api/v1/media/magazine/issues/');
      if (response != null && response['results'] != null) {
        final list = (response['results'] as List)
            .map((e) => DigitalMagazineIssue.fromJson(e))
            .toList();
        setState(() {
          _issues = list;
          if (_issues.isNotEmpty) {
            _selectedIssue = _issues.first;
          }
          _isLoading = false;
        });
      } else {
        _loadMockData();
      }
    } catch (e) {
      _loadMockData();
    }
  }

  void _loadMockData() {
    setState(() {
      _issues = [
        DigitalMagazineIssue(
          id: 1,
          title: 'شماره ویژه دی ماه ۱۴۰۵ - نشریه هاتف',
          publishDate: 'دی ۱۴۰۵',
          coverImageUrl: '',
          pageImages: [
            'https://via.placeholder.com/600x800/2196F3/FFFFFF?text=Page+1',
            'https://via.placeholder.com/600x800/4CAF50/FFFFFF?text=Page+2',
            'https://via.placeholder.com/600x800/FF9800/FFFFFF?text=Page+3',
          ],
          tableOfContents: [
            'سخن مدیر مدرسه - صفحه ۱',
            'گزارش فعالیت‌های علمی - صفحه ۲',
            'مقالات دانش‌آموزی - صفحه ۳',
          ],
        ),
      ];
      _selectedIssue = _issues.first;
      _isLoading = false;
    });
  }

  void _nextPage() {
    if (_selectedIssue != null && _currentPageIndex < _selectedIssue!.pageImages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  void _prevPage() {
    if (_selectedIssue != null && _currentPageIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  void _showTableOfContents() {
    if (_selectedIssue == null) return;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'فهرست مطالب نشریه',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Vazir'),
              ),
              const Divider(),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _selectedIssue!.tableOfContents.length,
                  itemBuilder: (context, index) {
                    return ListTile(
                      leading: const Icon(Icons.menu_book, color: Colors.indigo),
                      title: Text(
                        _selectedIssue!.tableOfContents[index],
                        style: const TextStyle(fontFamily: 'Vazir'),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        _pageController.jumpToPage(index);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: Column(
        children: [
          const SchoolHeader(title: 'نشریه دیجیتال هاتف'),
          const Ticker(text: 'اطلاعیه مهم: انتشار نسخه جدید نشریه دیجیتال هاتف || نظرات و پیشنهادات خود را از طریق بخش پشتیبانی ارسال کنید.'),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _selectedIssue == null
                    ? const Center(child: Text('نشریه‌ای یافت نشد', style: TextStyle(fontFamily: 'Vazir')))
                    : Column(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  PageView.builder(
                                    controller: _pageController,
                                    itemCount: _selectedIssue!.pageImages.length,
                                    onPageChanged: (index) {
                                      setState(() {
                                        _currentPageIndex = index;
                                      });
                                    },
                                    itemBuilder: (context, index) {
                                      return Container(
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(12),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(0.08),
                                              blurRadius: 8,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        clipBehavior: Clip.antiAlias,
                                        child: Image.network(
                                          _selectedIssue!.pageImages[index],
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) => Center(
                                            child: Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                const Icon(Icons.broken_image, size: 64, color: Colors.grey),
                                                const SizedBox(height: 8),
                                                Text(
                                                  'صفحه ${index + 1} نشریه',
                                                  style: const TextStyle(fontFamily: 'Vazir', color: Colors.grey),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  if (_currentPageIndex > 0)
                                    Positioned(
                                      right: 8,
                                      child: CircleAvatar(
                                        backgroundColor: Colors.black45,
                                        child: IconButton(
                                          icon: const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 18),
                                          onPressed: _prevPage,
                                        ),
                                      ),
                                    ),
                                  if (_currentPageIndex < _selectedIssue!.pageImages.length - 1)
                                    Positioned(
                                      left: 8,
                                      child: CircleAvatar(
                                        backgroundColor: Colors.black45,
                                        child: IconButton(
                                          icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 18),
                                          onPressed: _nextPage,
                                        ),
                                      ),
                                    ),
                                  Positioned(
                                    bottom: 12,
                                    left: 16,
                                    right: 16,
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        FloatingActionButton.small(
                                          heroTag: 'bookmark_btn',
                                          backgroundColor: Colors.white,
                                          foregroundColor: _isBookmarked ? Colors.amber : Colors.grey,
                                          onPressed: () {
                                            setState(() {
                                              _isBookmarked = !_isBookmarked;
                                            });
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  _isBookmarked ? 'صفحه به بوکمارک‌ها افزوده شد' : 'از بوکمارک‌ها حذف شد',
                                                  style: const TextStyle(fontFamily: 'Vazir'),
                                                ),
                                                duration: const Duration(seconds: 1),
                                              ),
                                            );
                                          },
                                          child: Icon(_isBookmarked ? Icons.bookmark : Icons.bookmark_border),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: Colors.black54,
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            'صفحه ${_currentPageIndex + 1} از ${_selectedIssue!.pageImages.length}',
                                            style: const TextStyle(color: Colors.white, fontFamily: 'Vazir', fontSize: 12),
                                          ),
                                        ),
                                        FloatingActionButton.small(
                                          heroTag: 'toc_btn',
                                          backgroundColor: Colors.indigo,
                                          foregroundColor: Colors.white,
                                          onPressed: _showTableOfContents,
                                          child: const Icon(Icons.list_alt),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
          ),
          AppBottomNav(
            currentIndex: _currentIndex,
            onTap: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
          ),
        ],
      ),
    );
  }
}
