import 'package:flutter/material.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({Key? key}) : super(key: key);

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

  void _showAnnouncementDialog(BuildContext context, Map<String, String> item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.all(20),
        content: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item['tab'] ?? '',
                      style: TextStyle(fontSize: 12, color: Colors.amber.shade900, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                item['title'] ?? '',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                textAlign: TextAlign.right,
              ),
              const SizedBox(height: 8),
              Text(
                'تاریخ انتشار: ${item['date']}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.right,
              ),
              const Divider(height: 20),
              Text(
                item['content'] ?? '',
                style: const TextStyle(fontSize: 14, color: Colors.black54, height: 1.5),
                textAlign: TextAlign.right,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3F51B5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text('بستن', style: TextStyle(color: Colors.white)),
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
                    onTap: () => _showAnnouncementDialog(context, item),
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
