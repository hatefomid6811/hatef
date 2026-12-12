// =====================================================================
// کل سورس بخش ثبت آگهی هاتف (شامل اسلایدر، تقویم شمسی، مراحل و پرداخت)
// =====================================================================
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart'; // تقویم شمسی

// ۱. صفحه اصلی ثبت آگهی و اسلایدر پویا (مدیریت سوپرادمین)
class AdSubmissionScreen extends StatefulWidget {
  @override
  _AdSubmissionScreenState createState() => _AdSubmissionScreenState();
}

class _AdSubmissionScreenState extends State<AdSubmissionScreen> {
  final PageController _pageController = PageController();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(Duration(seconds: 3), (timer) {
      if (_pageController.hasClients) {
        int nextPage = (_pageController.page?.toInt() ?? 0) + 1;
        if (nextPage > 2) nextPage = 0;
        _pageController.animateToPage(
          nextPage,
          duration: Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("سامانه ثبت آگهی - هاتف")),
      body: Column(
        children: [
          // اسلایدر ۳ طرح گرافیکی زیرین تحت مدیریت سوپرادمین
          SizedBox(
            height: 200,
            child: PageView.builder(
              controller: _pageController,
              itemCount: 3,
              itemBuilder: (context, index) {
                return Container(
                  margin: EdgeInsets.all(8),
                  color: Colors.blue[(index + 1) * 100],
                  child: Center(
                    child: Text(
                      "طرح گرافیکی شماره ${index + 1} (مدیریت سوپرادمین)",
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              },
            ),
          ),
          Spacer(),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: Size(double.infinity, 50)),
              onPressed: () => showAdSubmissionFlowDialog(context),
              child: Text("شروع ثبت آگهی جدید", style: TextStyle(fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }

  void showAdSubmissionFlowDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => AdSubmissionFlowModal(),
    );
  }
}

// ۲. مدال جریان سه‌مرحله‌ای (پنجره‌های شناور) با تقویم شمسی
class AdSubmissionFlowModal extends StatefulWidget {
  @override
  _AdSubmissionFlowModalState createState() => _AdSubmissionFlowModalState();
}

class _AdSubmissionFlowModalState extends State<AdSubmissionFlowModal> {
  int _currentStep = 1;

  // فیلدهای مرحله اول (پنجره اول)
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _nationalIdController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _brandNameController = TextEditingController();

  // فیلدهای مرحله دوم (پنجره دوم)
  final TextEditingController _adTitleController = TextEditingController();
  String _selectedScope = "ملی"; // ملی، استانی، شهر
  String _selectedPlacement = "صفحه اول"; // منوی کشویی پویا تحت مدیریت سوپرادمین
  
  // تاریخ شمسی پیش‌فرض (تاریخ امروز هجری شمسی)
  Jalali _selectedJalaliDate = Jalali.now();

  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      height: MediaQuery.of(context).size.height * 0.85,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("ثبت آگهی - مرحله $_currentStep از ۳", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              IconButton(icon: Icon(Icons.close), onPressed: () => Navigator.pop(context)),
            ],
          ),
          Divider(),
          Expanded(
            child: SingleChildScrollView(
              child: _currentStep == 1
                  ? _buildStepOne()
                  : _currentStep == 2
                      ? _buildStepTwo()
                      : _buildStepThree(),
            ),
          ),
        ],
      ),
    );
  }

  // پنجره شناور اول: اطلاعات پایه
  Widget _buildStepOne() {
    return Column(
      children: [
        TextField(
          controller: _fullNameController,
          decoration: InputDecoration(labelText: "نام و نام خانوادگی", border: OutlineInputBorder()),
        ),
        SizedBox(height: 15),
        TextField(
          controller: _nationalIdController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: "کد ملی", border: OutlineInputBorder()),
        ),
        SizedBox(height: 15),
        TextField(
          controller: _mobileController,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(labelText: "شماره موبایل (بدون نیاز به راستی‌آزمایی تطابق)", border: OutlineInputBorder()),
        ),
        SizedBox(height: 15),
        TextField(
          controller: _brandNameController,
          decoration: InputDecoration(labelText: "نام برند کسب و کار", border: OutlineInputBorder()),
        ),
        SizedBox(height: 30),
        ElevatedButton(
          style: ElevatedButton.styleFrom(minimumSize: Size(double.infinity, 45)),
          onPressed: () {
            if (_fullNameController.text.isEmpty || _mobileController.text.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("لطفاً فیلدهای ضروری را پر کنید")));
              return;
            }
            setState(() => _currentStep = 2);
          },
          child: Text("بعدی"),
        ),
      ],
    );
  }

  Future<Jalali?> _pickJalaliDate(BuildContext context) {
    return showModalBottomSheet<Jalali>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _JalaliDatePickerSheet(initial: _selectedJalaliDate),
    );
  }

  // پنجره شناور دوم: جزئیات، محدوده، جایگاه و تاریخ نشر شمسی
  Widget _buildStepTwo() {
    final dateFormatter = _selectedJalaliDate.formatter;
    String formattedDateString = "${dateFormatter.yyyy}/${dateFormatter.mm}/${dateFormatter.dd}";

    return Column(
      children: [
        TextField(
          controller: _adTitleController,
          decoration: InputDecoration(labelText: "عنوان آگهی (به صورت دستی)", border: OutlineInputBorder()),
        ),
        SizedBox(height: 15),
        DropdownButtonFormField<String>(
          value: _selectedScope,
          items: ["ملی", "استانی", "شهر"].map((scope) {
            return DropdownMenuItem(value: scope, child: Text(scope));
          }).toList(),
          onChanged: (val) => setState(() => _selectedScope = val!),
          decoration: InputDecoration(labelText: "محدوده نمایش", border: OutlineInputBorder()),
        ),
        SizedBox(height: 15),
        DropdownButtonFormField<String>(
          value: _selectedPlacement,
          items: ["صفحه اول", "صفحه دوم", "بنر ویژه هدر"].map((placement) {
            return DropdownMenuItem(value: placement, child: Text(placement));
          }).toList(),
          onChanged: (val) => setState(() => _selectedPlacement = val!),
          decoration: InputDecoration(labelText: "انتخاب جایگاه نشر (داینامیک سوپرادمین)", border: OutlineInputBorder()),
        ),
        SizedBox(height: 15),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text("تاریخ نشر (شمسی): $formattedDateString", style: TextStyle(fontWeight: FontWeight.bold)),
            TextButton(
              onPressed: () async {
                // استفاده از دیالوگ انتخاب تقویم شمسی
                final Jalali? picked = await _pickJalaliDate(context);
                if (picked != null) {
                  setState(() => _selectedJalaliDate = picked);
                }
              },
              child: Text("انتخاب از تقویم شمسی"),
            ),
          ],
        ),
        SizedBox(height: 30),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => _currentStep = 1),
                child: Text("بازگشت"),
              ),
            ),
            SizedBox(width: 15),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  if (_adTitleController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("عنوان آگهی الزامی است")));
                    return;
                  }
                  setState(() => _currentStep = 3);
                },
                child: Text("تایید و پیش‌فاکتور"),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // پنجره شناور سوم: پیش‌فاکتور و هدایت به درگاه پرداخت بانکی
  Widget _buildStepThree() {
    final dateFormatter = _selectedJalaliDate.formatter;
    String dateStr = "${dateFormatter.yyyy}/${dateFormatter.mm}/${dateFormatter.dd}";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("پیش‌فاکتور نهایی اطلاعات ثبت‌شده:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        SizedBox(height: 10),
        Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("نام کامل: ${_fullNameController.text}"),
                Text("کد ملی: ${_nationalIdController.text}"),
                Text("شماره موبایل: ${_mobileController.text}"),
                Text("برند کسب‌وکار: ${_brandNameController.text}"),
                Divider(),
                Text("عنوان آگهی: ${_adTitleController.text}"),
                Text("محدوده نمایش: $_selectedScope"),
                Text("جایگاه نشر: $_selectedPlacement"),
                Text("تاریخ نشر (شمسی): $dateStr"),
              ],
            ),
          ),
        ),
        SizedBox(height: 30),
        _isLoading
            ? Center(child: CircularProgressIndicator())
            : Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() => _currentStep = 2),
                      child: Text("ویرایش"),
                    ),
                  ),
                  SizedBox(width: 15),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                      onPressed: _processPaymentAndSubmit,
                      child: Text("تایید و انتقال به درگاه پرداخت", style: TextStyle(color: Colors.white)),
                    ),
                  ),
                ],
              ),
      ],
    );
  }

  // شبیه‌سازی درگاه پرداخت و ارسال خودکار پیامک با تاریخ شمسی
  void _processPaymentAndSubmit() async {
    setState(() => _isLoading = true);

    await Future.delayed(Duration(seconds: 2));

    final dateFormatter = _selectedJalaliDate.formatter;
    String dateStr = "${dateFormatter.yyyy}/${dateFormatter.mm}/${dateFormatter.dd}";

    // متن پیامک ارسالی خودکار پس از پرداخت موفق:
    /*
    «کاربر گرامی، آگهی شما با موفقیت ثبت و پرداخت گردید.
    عنوان آگهی: ${_adTitleController.text}
    محدوده نشر: $_selectedScope
    جایگاه نشر: $_selectedPlacement
    تاریخ نشر: $dateStr
    با تشکر از اعتماد شما - سامانه هاتف»
    */

    setState(() => _isLoading = false);
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("پرداخت موفق و پیامک تایید با تاریخ شمسی ارسال شد.")),
    );
  }
}

// =====================================================================
// انتخابگر تاریخ شمسی (چرخ سال/ماه/روز) - بدون وابستگی به پکیج خارجی
// =====================================================================
class _JalaliDatePickerSheet extends StatefulWidget {
  final Jalali initial;
  const _JalaliDatePickerSheet({required this.initial});

  @override
  State<_JalaliDatePickerSheet> createState() => _JalaliDatePickerSheetState();
}

class _JalaliDatePickerSheetState extends State<_JalaliDatePickerSheet> {
  static const List<String> _monthNames = <String>[
    'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
    'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
  ];
  static const int _firstYear = 1300;
  static const int _lastYear = 1420;

  late int _year;
  late int _month;
  late int _day;
  late FixedExtentScrollController _yearCtrl;
  late FixedExtentScrollController _monthCtrl;
  late FixedExtentScrollController _dayCtrl;

  static bool _isLeap(int y) => ((y + 38) * 682) % 2816 < 682;

  static int _daysInMonth(int y, int m) {
    if (m <= 6) return 31;
    if (m <= 11) return 30;
    return _isLeap(y) ? 30 : 29;
  }

  @override
  void initState() {
    super.initState();
    _year = widget.initial.year.clamp(_firstYear, _lastYear);
    _month = widget.initial.month.clamp(1, 12);
    _day = widget.initial.day;
    final int maxDay = _daysInMonth(_year, _month);
    if (_day > maxDay) _day = maxDay;
    if (_day < 1) _day = 1;
    _yearCtrl = FixedExtentScrollController(initialItem: _year - _firstYear);
    _monthCtrl = FixedExtentScrollController(initialItem: _month - 1);
    _dayCtrl = FixedExtentScrollController(initialItem: _day - 1);
  }

  @override
  void dispose() {
    _yearCtrl.dispose();
    _monthCtrl.dispose();
    _dayCtrl.dispose();
    super.dispose();
  }

  void _onYearChanged(int index) {
    setState(() {
      _year = _firstYear + index;
      final int maxDay = _daysInMonth(_year, _month);
      if (_day > maxDay) {
        _day = maxDay;
        _dayCtrl.dispose();
        _dayCtrl = FixedExtentScrollController(initialItem: _day - 1);
      }
    });
  }

  void _onMonthChanged(int index) {
    setState(() {
      _month = index + 1;
      final int maxDay = _daysInMonth(_year, _month);
      if (_day > maxDay) {
        _day = maxDay;
        _dayCtrl.dispose();
        _dayCtrl = FixedExtentScrollController(initialItem: _day - 1);
      }
    });
  }

  Widget _wheel({
    required FixedExtentScrollController controller,
    required int count,
    required ValueChanged<int> onChanged,
    required String Function(int) label,
    required double width,
  }) {
    return SizedBox(
      width: width,
      height: 190,
      child: ListWheelScrollView.useDelegate(
        controller: controller,
        itemExtent: 42,
        diameterRatio: 1.6,
        perspective: 0.004,
        physics: const FixedExtentScrollPhysics(),
        onSelectedItemChanged: onChanged,
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: count,
          builder: (BuildContext context, int index) {
            return Center(
              child: Text(
                label(index),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Vazirmatn',
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int maxDay = _daysInMonth(_year, _month);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'انتخاب تاریخ شمسی',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('انصراف'),
                  ),
                ],
              ),
              const Divider(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  _wheel(
                    controller: _yearCtrl,
                    count: _lastYear - _firstYear + 1,
                    onChanged: _onYearChanged,
                    label: (int i) => '${_firstYear + i}',
                    width: 92,
                  ),
                  _wheel(
                    controller: _monthCtrl,
                    count: 12,
                    onChanged: _onMonthChanged,
                    label: (int i) => _monthNames[i],
                    width: 110,
                  ),
                  _wheel(
                    controller: _dayCtrl,
                    count: maxDay,
                    onChanged: (int i) => setState(() => _day = i + 1),
                    label: (int i) => '${i + 1}',
                    width: 72,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(context, Jalali(_year, _month, _day));
                  },
                  child: const Text(
                    'تأیید تاریخ',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
