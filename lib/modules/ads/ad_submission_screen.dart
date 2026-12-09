// =====================================================================
// کل سورس بخش ثبت آگهی هاتف (شامل اسلایدر، تقویم شمسی، مراحل و پرداخت)
// =====================================================================
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart'; // استفاده از پکیج استاندارد تقویم شمسی
import '../../widgets/shell_router.dart';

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
      appBar: ShellRouter.insideShell(context) ? null : AppBar(title: Text("سامانه ثبت آگهی - هاتف")),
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
                // انتخاب تاریخ از تقویم میلادی و تبدیل به شمسی
                final DateTime? picked = await showDatePicker(
                  context: context,
                  initialDate: _selectedJalaliDate.toDateTime(),
                  firstDate: Jalali(1400, 1, 1).toDateTime(),
                  lastDate: Jalali(1410, 12, 29).toDateTime(),
                );
                if (picked != null) {
                  setState(() => _selectedJalaliDate = Jalali.fromDateTime(picked));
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