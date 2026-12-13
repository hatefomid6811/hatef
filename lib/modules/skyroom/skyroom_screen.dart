// ==============================================================================
// نسخه نهایی و کاملاً واقعی صفحه کلاس‌های آنلاین (Skyroom Screen)
// سازگار با ApiClient و مدل استاندارد SkyroomSession در هاتف (نسخه ۹۵۱۰)
// ==============================================================================

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../widgets/app_header.dart';
import '../../services/api_client.dart';
import '../../widgets/shell_router.dart';

class ClassOnlineScreen extends StatefulWidget {
  const ClassOnlineScreen({Key? key}) : super(key: key);

  @override
  State<ClassOnlineScreen> createState() => _ClassOnlineScreenState();
}

class _ClassOnlineScreenState extends State<ClassOnlineScreen> {
  late PageController _sliderController;
  int _currentBannerIndex = 0;
  Timer? _sliderTimer;

  // وضعیت‌های بارگذاری و لیست جلسات واقعی از بک‌اند
  bool _isLoading = true;
  List<Map<String, dynamic>> _liveSessions = [];
  String? _errorMessage;

  // لیست بنرهای ثابت بالای صفحه
  final List<String> _mediaSlides = [
    'assets/images/hatef_logo.webp',
    'assets/images/urgent_news.webp',
    'assets/images/photo_1792589527432.webp',
  ];

  @override
  void initState() {
    super.initState();
    _sliderController = PageController(initialPage: 0);

    // تایمر اسلایدر رسانه‌ای (هر ۳ ثانیه)
    _sliderTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (_sliderController.hasClients) {
        int nextPage = _currentBannerIndex + 1;
        if (nextPage >= _mediaSlides.length) {
          nextPage = 0;
        }
        _sliderController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
        setState(() {
          _currentBannerIndex = nextPage;
        });
      }
    });

    // فراخوانی API برای دریافت جلسات زنده اسکای‌روم
    _fetchLiveSessions();
  }

  Future<void> _fetchLiveSessions() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // درخواست به endpoint واقعی جلسات زنده اسکای‌روم
      final response = await ApiClient.get('/api/v1/sessions/?effective_status=live');
      
      List<Map<String, dynamic>> parsedList = [];
      if (response is Map && response.containsKey('results')) {
        final results = response['results'] as List<dynamic>? ?? [];
        parsedList = results.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } else if (response is List) {
        parsedList = response.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }

      if (!mounted) return;
      setState(() {
        _liveSessions = parsedList;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'خطا در بارگذاری جلسات زنده. لطفاً مجدداً تلاش کنید.';
      });
    }
  }

  @override
  void dispose() {
    _sliderTimer?.cancel();
    _sliderController.dispose();
    super.dispose();
  }

  // متد امن اتصال به اسکای‌روم با url_launcher
  Future<void> _joinClass(String url) async {
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لینک ورود به کلاس معتبر نمی‌باشد.')),
      );
      return;
    }
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('امکان باز کردن لینک کلاس وجود ندارد.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ShellRouter.pageBackground(context, Theme.of(context)),
      body: SafeArea(
        child: Column(
          children: [
            // سربرگ استاندارد هاتف (شامل Ticker داخلی)
            if (!ShellRouter.insideShell(context))
              const SchoolHeader(title: 'کلاس آنلاین و جلسات زنده'),

            Expanded(
              child: RefreshIndicator(
                onRefresh: _fetchLiveSessions,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ۱. اسلایدر رسانه‌ای بالای صفحه
                      SizedBox(
                        height: 160,
                        child: PageView.builder(
                          controller: _sliderController,
                          onPageChanged: (index) {
                            setState(() {
                              _currentBannerIndex = index;
                            });
                          },
                          itemCount: _mediaSlides.length,
                          itemBuilder: (context, index) {
                            return Container(
                              margin: const EdgeInsets.symmetric(horizontal: 4.0),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                color: Colors.grey[200],
                                image: DecorationImage(
                                  image: AssetImage(_mediaSlides[index]),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ۲. عنوان بخش جلسات
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'جلسات و کلاس‌های آنلاین فعال',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2D3748),
                            ),
                          ),
                          if (_isLoading)
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // ۳. نمایش محتوا بر اساس وضعیت دریافت داده
                      if (_isLoading && _liveSessions.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 32),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (_errorMessage != null && _liveSessions.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(20),
                          alignment: Alignment.center,
                          child: Column(
                            children: [
                              Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
                              const SizedBox(height: 8),
                              ElevatedButton(
                                onPressed: _fetchLiveSessions,
                                child: const Text('تلاش مجدد'),
                              ),
                            ],
                          ),
                        )
                      else if (_liveSessions.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(24),
                          alignment: Alignment.center,
                          child: const Text(
                            'در حال حاضر هیچ کلاس یا جلسه فعالی وجود ندارد.',
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _liveSessions.length,
                          itemBuilder: (context, index) {
                            final session = _liveSessions[index];
                            final title = session['title']?.toString() ?? 'کلاس آنلاین';
                            final effectiveLabel = session['effective_status_label']?.toString() ?? 'در حال برگزاری';
                            final effectiveStatus = session['effective_status']?.toString() ?? 'live';
                            final roomUrl = session['room_url']?.toString() ?? '';
                            final startTimeFormatted = session['start_time_formatted']?.toString() ?? '';
                            final canJoin = session['can_join'] == true || effectiveStatus == 'live';

                            Color badgeColor = Colors.green;
                            if (effectiveStatus == 'scheduled') badgeColor = Colors.blue;
                            if (effectiveStatus == 'ended') badgeColor = Colors.grey;

                            return Card(
                              elevation: 2,
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            title,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: badgeColor.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            effectiveLabel,
                                            style: TextStyle(
                                              color: badgeColor,
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    if (startTimeFormatted.isNotEmpty)
                                      Text(
                                        'زمان شروع: $startTimeFormatted',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        onPressed: canJoin ? () => _joinClass(roomUrl) : null,
                                        icon: const Icon(Icons.videocam, color: Colors.white),
                                        label: Text(
                                          canJoin ? 'ورود به کلاس آنلاین (اسکای‌روم)' : 'جلسه در حال حاضر فعال نیست',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: canJoin ? const Color(0xFF0056D2) : Colors.grey,
                                          padding: const EdgeInsets.symmetric(vertical: 12),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
