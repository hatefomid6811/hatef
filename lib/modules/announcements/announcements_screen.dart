import 'package:flutter/material.dart';

class AnnouncementsScreen extends StatefulWidget {
  final dynamic apiClient;
  const AnnouncementsScreen({Key? key, this.apiClient}) : super(key: key);

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  int _selectedTab = 0;

  final List<String> _tabs = ['همه', 'اخبار مدرسه', 'اطلاعیه عمومی', 'اطلاعیه اختصاصی', 'رویدادهای آموزشی'];

  final List<Map<String, String>> _items = [
    {
      'tab': 'رویدادهای آموزشی',
      'title': 'کارگاه رباتیک - ثبت‌نام آزاد',
      'date': '۱۴۰۵/۰۹/۰۸',
      'content': 'کارگاه رباتیک روزهای دوشنبه ساعت ۱۴ در آزمایشگاه برگزار می‌شود؛ ثبت‌نام آزاد است.'
    },
    {
      'tab': 'اطلاعیه عمومی',
      'title': 'اطلاعیه مهم مدیریت مدرسه',
      'date': '۱۴۰۵/۰۹/۰۷',
      'content': 'دانش‌آموزان عزیز لطفاً فرم‌های رضایت‌نامه اردو را تا پایان هفته تحویل دهند.'
    },
    {
      'tab': 'اخبار مدرسه',
      'title': 'افتخارآفرینی در مسابقات علمی',
      'date': '۱۴۰۵/۰۹/۰۵',
      'content': 'تیم المپیاد مدرسه موفق به کسب مدال طلا در مسابقات استانی شد.'
    },
    {
      'tab': 'اطلاعیه اختصاصی',
      'title': 'جلسه شورای دبیران و اولیاء',
      'date': '۱۴۰۵/۰۹/۰۲',
      'content': 'جلسه مشترک با اولیای پایه‌ی دهم روز پنجشنبه برگزار می‌گردد.'
    },
  ];

  void _showChalkboardDialog(BuildContext context, Map<String, String> item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.transparent,
        contentPadding: EdgeInsets.zero,
        content: Container(
          width: 320,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1B4D3E),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white70, width: 2),
            boxShadow: const [
              BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 5))
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    item['tab'] ?? 'رویداد ها و اخبار',
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(color: Colors.white54),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item['title'] ?? '', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87)),
                    const SizedBox(height: 4),
                    Text('تاریخ انتشار: ${item['date']}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 8),
                    Text(item['content'] ?? '', style: const TextStyle(fontSize: 14, color: Colors.black54)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredItems = _selectedTab == 0
        ? _items
        : _items.where((item) => item['tab'] == _tabs[_selectedTab]).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('اعلانات و اخبار'),
        backgroundColor: const Color(0xFF1B4D3E),
      ),
      body: Column(
        children: [
          Container(
            height: 50,
            color: Colors.grey.shade100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _tabs.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: ChoiceChip(
                    label: Text(_tabs[index]),
                    selected: _selectedTab == index,
                    onSelected: (selected) {
                      setState(() {
                        _selectedTab = index;
                      });
                    },
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: filteredItems.length,
              itemBuilder: (context, index) {
                final item = filteredItems[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    title: Text(item['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(item['content'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: Text(item['date'] ?? '', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    onTap: () => _showChalkboardDialog(context, item),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
