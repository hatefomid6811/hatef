import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:hatef_mobile/utils/app_ui_standards.dart';
import 'package:hatef_mobile/modules/messages/live_event_service.dart';

class LiveEventDialog extends StatefulWidget {
  final int? existingReportId;
  final String? initialTitle;
  final String? initialBody;
  final int? schoolId;
  const LiveEventDialog({Key? key, this.existingReportId, this.initialTitle, this.initialBody, this.schoolId}) : super(key: key);
  static Future<bool?> show(BuildContext context, {int? existingReportId, String? initialTitle, String? initialBody, int? schoolId}) {
    return showDialog<bool>(context: context, barrierDismissible: false, builder: (context) => Directionality(textDirection: TextDirection.rtl, child: LiveEventDialog(existingReportId: existingReportId, initialTitle: initialTitle, initialBody: initialBody, schoolId: schoolId)));
  }
  @override
  State<LiveEventDialog> createState() => _LiveEventDialogState();
}

class _LiveEventDialogState extends State<LiveEventDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;
  File? _selectedImage;
  bool _isSubmitting = false;
  final ImagePicker _picker = ImagePicker();
  bool get _isEditMode => widget.existingReportId != null;
  @override
  void initState() { super.initState(); _titleController = TextEditingController(text: widget.initialTitle ?? ''); _bodyController = TextEditingController(text: widget.initialBody ?? ''); }
  @override
  void dispose() { _titleController.dispose(); _bodyController.dispose(); super.dispose(); }
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(source: source, maxWidth: 1600, maxHeight: 1600, imageQuality: 85);
      if (file != null) setState(() { _selectedImage = File(file.path); });
    } catch (e) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('خطا در انتخاب تصویر'))); }
  }
  void _showImageSourceActionSheet() {
    showModalBottomSheet(context: context, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))), builder: (context) => Directionality(textDirection: TextDirection.rtl, child: SafeArea(child: Wrap(children: [
      ListTile(leading: const Icon(Icons.camera_alt, color: AppColors.primary), title: const Text('ثبت عکس با دوربین'), onTap: () { Navigator.pop(context); _pickImage(ImageSource.camera); }),
      ListTile(leading: const Icon(Icons.photo_library, color: AppColors.primary), title: const Text('انتخاب از گالری'), onTap: () { Navigator.pop(context); _pickImage(ImageSource.gallery); }),
    ]))));
  }
  Future<void> _handleSubmit() async {
    final title = _titleController.text.trim(); final body = _bodyController.text.trim();
    if (body.isEmpty && _selectedImage == null) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لطفاً متن گزارش یا عکس را ضمیمه کنید.'))); return; }
    setState(() => _isSubmitting = true);
    bool success;
    if (_isEditMode) { success = await LiveEventService.updateReport(reportId: widget.existingReportId!, title: title, body: body, imageFile: _selectedImage); }
    else { success = await LiveEventService.sendReport(title: title, body: body, imageFile: _selectedImage, schoolId: widget.schoolId); }
    setState(() => _isSubmitting = false);
    if (success) { if (mounted) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: AppColors.success, content: Text(_isEditMode ? 'گزارش با موفقیت ویرایش شد.' : 'گزارش رویداد هم‌زمان برای مدیر و کانال‌ها ارسال شد.'))); Navigator.of(context).pop(true); } }
    else if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: AppColors.error, content: Text('خطا در برقراری ارتباط با سرور. لطفاً مجدداً تلاش فرمایید.'))); }
  }
  @override
  Widget build(BuildContext context) => Dialog(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), child: Container(padding: const EdgeInsets.all(16), width: MediaQuery.of(context).size.width * 0.9, constraints: const BoxConstraints(maxWidth: 480), child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Row(children: [Icon(_isEditMode ? Icons.edit_note : Icons.campaign_rounded, color: AppColors.primary, size: 28), const SizedBox(width: 8), Expanded(child: Text(_isEditMode ? 'ویرایش گزارش رویداد' : 'ثبت سریع گزارش اردو و مسابقات', style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary))), IconButton(icon: const Icon(Icons.close), onPressed: _isSubmitting ? null : () => Navigator.pop(context))]),
    const Divider(), const SizedBox(height: 8),
    TextField(controller: _titleController, decoration: InputDecoration(labelText: 'عنوان رویداد / مرحله (اختیاری)', hintText: 'مثال: رسیدن به اردوگاه، پایان مسابقه اول', prefixIcon: const Icon(Icons.title, size: 20), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12))),
    const SizedBox(height: 12), TextField(controller: _bodyController, maxLines: 4, decoration: InputDecoration(labelText: 'شرح وضعیت و توضیحات لحظه‌ای *', hintText: 'شرح وضعیت دانش‌آموزان، روند مسابقه یا برنامه جاری...', alignLabelWithHint: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), contentPadding: const EdgeInsets.all(12))),
    const SizedBox(height: 12),
    if (_selectedImage != null) Stack(alignment: Alignment.topRight, children: [ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(_selectedImage!, height: 150, width: double.infinity, fit: BoxFit.cover)), IconButton(icon: const CircleAvatar(backgroundColor: Colors.black54, radius: 14, child: Icon(Icons.close, size: 16, color: Colors.white)), onPressed: () => setState(() => _selectedImage = null))]) else OutlinedButton.icon(onPressed: _showImageSourceActionSheet, icon: const Icon(Icons.add_a_photo_outlined), label: const Text('پیوست عکس (دوربین یا گالری)'), style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)))),
    const SizedBox(height: 16), Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8)), child: Row(children: [const Icon(Icons.info_outline, size: 18, color: Colors.blue), const SizedBox(width: 8), Expanded(child: Text('این گزارش خودکار برای مدیر و در دو کانال اولیا و دانش‌آموزان منتشر می‌شود.', style: TextStyle(fontSize: 11, color: Colors.blue.shade900)))])),
    const SizedBox(height: 16), Row(children: [Expanded(child: OutlinedButton(onPressed: _isSubmitting ? null : () => Navigator.pop(context), child: const Text('انصراف'))), const SizedBox(width: 8), Expanded(flex: 2, child: ElevatedButton.icon(onPressed: _isSubmitting ? null : _handleSubmit, icon: _isSubmitting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Icon(_isEditMode ? Icons.check : Icons.send), label: Text(_isSubmitting ? 'در حال پردازش...' : (_isEditMode ? 'ثبت ویرایش' : 'ارسال زنده گزارش')), style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)))))])
  ]))));
}
