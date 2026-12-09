import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../../services/counseling_api_service.dart';
import '../../widgets/shell_router.dart';

class MediaPublicationsFormScreen extends StatefulWidget {
  final String moduleType; // 'gallery', 'digital_magazine', 'wall_newspaper', 'podcast'

  const MediaPublicationsFormScreen({Key? key, required this.moduleType}) : super(key: key);

  @override
  State<MediaPublicationsFormScreen> createState() => _MediaPublicationsFormScreenState();
}

class _MediaPublicationsFormScreenState extends State<MediaPublicationsFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _subTitleOrProducersController = TextEditingController();
  
  File? _singleImage;
  List<File> _multipleImages = [];
  File? _audioFile;
  bool _isLoading = false;

  final CounselingApiService _apiService = CounselingApiService();

  Future<void> _pickSingleImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() => _singleImage = File(picked.path));
    }
  }

  Future<void> _pickMultipleImages() async {
    final pickedFiles = await ImagePicker().pickMultiImage();
    if (pickedFiles.isNotEmpty) {
      setState(() {
        _multipleImages = pickedFiles.map((e) => File(e.path)).toList();
      });
    }
  }

  Future<void> _pickAudioFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(type: FileType.audio);
    if (result != null && result.files.single.path != null) {
      setState(() => _audioFile = File(result.files.single.path!));
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      String endpoint = '';
      Map<String, dynamic> fields = {'title': _titleController.text};
      File? mainFile = _singleImage;
      List<File>? multiFiles;

      switch (widget.moduleType) {
        case 'gallery':
          endpoint = '/api/v1/media/galleries/';
          break;
        case 'digital_magazine':
          endpoint = '/api/v1/media/magazines/';
          multiFiles = _multipleImages;
          break;
        case 'wall_newspaper':
          endpoint = '/api/v1/media/wall-newspapers/';
          break;
        case 'podcast':
          endpoint = '/api/v1/media/podcasts/';
          fields['producers'] = _subTitleOrProducersController.text;
          mainFile = _audioFile;
          break;
      }

      await _apiService.submitModuleContent(
        endpoint: endpoint,
        fields: fields,
        file: mainFile,
        multipleFiles: multiFiles,
        idempotencyKey: DateTime.now().millisecondsSinceEpoch.toString(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اطلاعات با موفقیت بارگذاری و منتشر شد.'), backgroundColor: Colors.green),
      );
      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا: ${e.toString()}'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ShellRouter.insideShell(context) ? null : AppBar(title: Text(_getAppBarTitle())),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'عنوان (کادر متن پایین یا بالا)'),
                validator: (val) => val == null || val.isEmpty ? 'ورود عنوان الزامی است' : null,
              ),
              const SizedBox(height: 16),
              
              if (widget.moduleType == 'podcast') ...[
                TextFormField(
                  controller: _subTitleOrProducersController,
                  decoration: const InputDecoration(labelText: 'عوامل تهیه‌کننده (مستطیل عمودی چپ)'),
                  validator: (val) => val == null || val.isEmpty ? 'ورود نام عوامل الزامی است' : null,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _pickAudioFile,
                  icon: const Icon(Icons.audiotrack),
                  label: Text(_audioFile == null ? 'انتخاب فایل صوتی پادکست' : 'فایل انتخاب شد ✅'),
                ),
              ] else if (widget.moduleType == 'digital_magazine') ...[
                ElevatedButton.icon(
                  onPressed: _pickMultipleImages,
                  icon: const Icon(Icons.library_books),
                  label: Text(_multipleImages.isEmpty ? 'انتخاب تصاویر صفحات نشریه' : '${_multipleImages.length} صفحه انتخاب شد ✅'),
                ),
              ] else ...[
                ElevatedButton.icon(
                  onPressed: _pickSingleImage,
                  icon: const Icon(Icons.image),
                  label: Text(_singleImage == null ? 'انتخاب تصویر (گالری / روزنامه)' : 'تصویر انتخاب شد ✅'),
                ),
              ],

              const SizedBox(height: 32),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, padding: const EdgeInsets.symmetric(vertical: 14)),
                      onPressed: _submitForm,
                      child: const Text('انتشار و ارسال به سرور', style: TextStyle(color: Colors.white, fontSize: 16)),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  String _getAppBarTitle() {
    switch (widget.moduleType) {
      case 'gallery': return 'بارگذاری گالری تصاویر';
      case 'digital_magazine': return 'بارگذاری نشریه دیجیتال';
      case 'wall_newspaper': return 'بارگذاری روزنامه دیواری';
      case 'podcast': return 'بارگذاری پادکست';
      default: return 'مدیریت محتوا';
    }
  }
}
