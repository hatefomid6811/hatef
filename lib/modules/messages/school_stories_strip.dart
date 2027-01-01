import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/api_client.dart';
import 'school_stories_api.dart';

class SchoolStoriesStrip extends StatefulWidget {
  const SchoolStoriesStrip({super.key});

  @override
  State<SchoolStoriesStrip> createState() => _SchoolStoriesStripState();
}

class _SchoolStoriesStripState extends State<SchoolStoriesStrip>
    with WidgetsBindingObserver {
  SchoolStorySession? _session;
  List<SchoolStory> _stories = [];
  Map<String, String> _tracks = {};
  String? _classroom;
  Timer? _timer;
  int _revision = 0;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ApiClient.tenantChanges.addListener(_reset);
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 45), (_) {
      if (_foreground && ModalRoute.of(context)?.isCurrent == true) _refresh();
    });
  }

  void _reset() => _refresh(clear: true);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) _reset();
  }

  Future<void> _refresh({bool clear = false}) async {
    final revision = ++_revision;
    if (clear && mounted) setState(() { _session = null; _stories = []; });
    try {
      final session = await SchoolStorySession.open();
      if (session == null) throw const SchoolStoryException(401);
      final data = await session.list();
      final stories = (data['stories'] as List).map((row) => SchoolStory(row as Map<String, dynamic>)).toList();
      final tracks = <String, String>{for (final row in data['tracks'] as List)
        row['id'] as String: row['title'] as String};
      final classroom = data['audience'] == 'classroom'
          ? data['classroom'] as String
          : null;
      if (!mounted || revision != _revision || !session.current) return;
      setState(() {
        _session = session;
        _stories = stories;
        _tracks = tracks;
        _classroom = classroom;
      });
    } catch (_) {
      if (mounted && revision == _revision) setState(() { _session = null; _stories = []; });
    }
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));
    if (mounted) await _refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    ApiClient.tenantChanges.removeListener(_reset);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    if (session == null || !session.current) return const SizedBox.shrink();
    final stories = _stories.where((story) => story.active).toList();
    final classroom = _classroom;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 5, 12, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(classroom == null ? 'قاب مدرسه' : 'استوری کلاس · $classroom',
          style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 5),
        SizedBox(height: 82, child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: stories.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return _frame('استوری جدید', const Icon(Icons.add_a_photo_outlined),
                  false, () => _open(_PublishStory(
                    session: session, tracks: _tracks, classroom: classroom)));
            }
            final story = stories[index - 1];
            return _frame(story.author,
              _StoryThumbnail(key: ValueKey((session.tenant, story.id)), session: session, story: story),
              !story.seen, () => _open(_StoryViewer(session: session, stories: stories, start: index - 1)));
          },
        )),
      ]),
    );
  }

  Widget _frame(String label, Widget icon, bool unread, VoidCallback onTap) =>
      SizedBox(width: 80, child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(14),
        child: Column(children: [
          Container(width: 58, height: 58, padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(14),
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(color: unread ? const Color(0xff27835a) : Colors.grey, width: 2)),
            child: ClipRRect(borderRadius: BorderRadius.circular(10), child: icon)),
          const SizedBox(height: 3),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
        ])));
}

class _StoryThumbnail extends StatefulWidget {
  const _StoryThumbnail({super.key, required this.session, required this.story});
  final SchoolStorySession session;
  final SchoolStory story;

  @override
  State<_StoryThumbnail> createState() => _StoryThumbnailState();
}

class _StoryThumbnailState extends State<_StoryThumbnail> {
  late final _image = widget.session.media(widget.story.id, 'thumbnail');

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(future: _image,
    builder: (context, snapshot) => snapshot.hasData && widget.session.current && widget.story.active
        ? _PrivateImage(bytes: snapshot.data!, fit: BoxFit.cover)
        : const Icon(Icons.photo_outlined));
}

class _PrivateImage extends StatefulWidget {
  const _PrivateImage({required this.bytes, required this.fit});
  final Uint8List bytes;
  final BoxFit fit;
  @override
  State<_PrivateImage> createState() => _PrivateImageState();
}

class _PrivateImageState extends State<_PrivateImage> {
  @override
  void didUpdateWidget(covariant _PrivateImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bytes != widget.bytes) MemoryImage(oldWidget.bytes).evict();
  }

  @override
  void dispose() {
    MemoryImage(widget.bytes).evict();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Image.memory(widget.bytes, fit: widget.fit,
    errorBuilder: (_, __, ___) => const Center(child: Text('نمایش عکس ممکن نشد.')));
}

class _PublishStory extends StatefulWidget {
  const _PublishStory({required this.session, required this.tracks, required this.classroom});
  final SchoolStorySession session;
  final Map<String, String> tracks;
  final String? classroom;
  @override
  State<_PublishStory> createState() => _PublishStoryState();
}

class _PublishStoryState extends State<_PublishStory> {
  XFile? _file;
  Uint8List? _preview;
  String? _track, _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    ApiClient.tenantChanges.addListener(_accountChanged);
  }

  void _accountChanged() => setState(() { _file = null; _preview = null; });

  @override
  void dispose() {
    ApiClient.tenantChanges.removeListener(_accountChanged);
    super.dispose();
  }

  Future<void> _choose() async {
    setState(() { _busy = true; _error = null; });
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery,
          maxWidth: 1440, maxHeight: 1440, imageQuality: 88);
      if (file == null || !mounted) return;
      if (await file.length() > 8 * 1024 * 1024) {
        if (mounted) setState(() => _error = 'اندازهٔ عکس بیش از ۸ مگابایت است.');
        return;
      }
      final bytes = await file.readAsBytes();
      if (mounted && widget.session.current) setState(() { _file = file; _preview = bytes; });
    } catch (_) {
      if (mounted) setState(() => _error = 'باز کردن عکس ممکن نشد.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _publish() async {
    final file = _file;
    final bytes = _preview;
    if (file == null || bytes == null || _busy || !widget.session.current) return;
    setState(() { _busy = true; _error = null; });
    try {
      await widget.session.publish(file, bytes, _track);
      if (mounted && ModalRoute.of(context)?.isCurrent == true) Navigator.of(context).pop();
    } on SchoolStoryException catch (error) {
      if (mounted) setState(() => _error = error.status == 400
          ? 'عکس یا موسیقی پذیرفته نشد، یا ظرفیت استوری‌های فعال پر است.'
          : 'انتشار انجام نشد. دسترسی یا اتصال را بررسی کنید.');
    } catch (_) {
      if (mounted) setState(() => _error = 'نتیجهٔ انتشار مشخص نیست؛ قبل از تلاش دوباره صندوق پیام‌ها را بررسی کنید.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(textDirection: TextDirection.rtl,
    child: Scaffold(appBar: AppBar(title: const Text('استوری جدید')),
      body: !widget.session.current ? const Center(child: Text('حساب یا مدرسه تغییر کرده است.')) :
      SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
        Text(widget.classroom == null
            ? 'عکس فقط برای کادر همین مدرسه منتشر می‌شود و تا ۲۴ ساعت در دسترس است.'
            : 'عکس فقط برای هم‌کلاسی‌های شما در همین مدرسه (${widget.classroom}) '
              'منتشر می‌شود و تا ۲۴ ساعت در دسترس است.'),
        if (_preview case final bytes?) Padding(padding: const EdgeInsets.symmetric(vertical: 12),
          child: SizedBox(height: 240, child: _PrivateImage(bytes: bytes, fit: BoxFit.contain))),
        OutlinedButton.icon(onPressed: _busy ? null : _choose,
          icon: const Icon(Icons.photo_library_outlined), label: const Text('انتخاب عکس از گالری')),
        if (widget.tracks.isNotEmpty) DropdownButtonFormField<String>(
          decoration: const InputDecoration(labelText: 'موسیقی پس‌زمینه'),
          value: _track ?? '',
          items: [const DropdownMenuItem(value: '', child: Text('بدون موسیقی')),
            for (final track in widget.tracks.entries)
              DropdownMenuItem(value: track.key, child: Text(track.value))],
          onChanged: _busy ? null : (value) => setState(() => _track = value == '' ? null : value),
        ),
        if (_error case final error?) Padding(padding: const EdgeInsets.all(8), child: Text(error)),
        FilledButton(onPressed: _file == null || _busy ? null : _publish,
          child: Text(_busy ? 'لطفاً صبر کنید…' : 'انتشار')),
      ]))));
}

class _StoryViewer extends StatefulWidget {
  const _StoryViewer({required this.session, required this.stories, required this.start});
  final SchoolStorySession session;
  final List<SchoolStory> stories;
  final int start;
  @override
  State<_StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<_StoryViewer> {
  late final List<SchoolStory> _stories = List.of(widget.stories);
  late int _index = widget.start;

  void _removed() {
    setState(() {
      _stories.removeAt(_index);
      if (_index >= _stories.length && _index > 0) _index--;
    });
    if (_stories.isEmpty && ModalRoute.of(context)?.isCurrent == true) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Directionality(textDirection: TextDirection.rtl,
    child: _stories.isEmpty ? const Scaffold() : _StoryFrame(
      key: ValueKey(_stories[_index].id), session: widget.session, story: _stories[_index],
      previous: _index == 0 ? null : () => setState(() => _index--),
      next: _index == _stories.length - 1 ? null : () => setState(() => _index++),
      removed: _removed));
}

class _StoryFrame extends StatefulWidget {
  const _StoryFrame({super.key, required this.session, required this.story,
      required this.previous, required this.next, required this.removed});
  final SchoolStorySession session;
  final SchoolStory story;
  final VoidCallback? previous, next;
  final VoidCallback removed;
  @override
  State<_StoryFrame> createState() => _StoryFrameState();
}

class _StoryFrameState extends State<_StoryFrame> with WidgetsBindingObserver {
  Uint8List? _photo;
  AudioPlayer? _player;
  StreamSubscription<void>? _completion;
  Timer? _timer;
  int _audioRevision = 0;
  bool _loading = true, _audioBusy = false, _playing = false, _deleting = false;
  String? _error;
  bool get _available => widget.session.current && widget.story.active;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ApiClient.tenantChanges.addListener(_validate);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _validate());
    _load();
  }

  void _validate() {
    if (_available) return;
    _stopAudio();
    if (_photo != null || _loading) setState(() { _photo = null; _loading = false; });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _stopAudio();
    else _validate();
  }

  Future<void> _load() async {
    try {
      if (!_available) return;
      final photo = await widget.session.media(widget.story.id, 'photo');
      if (!mounted || !_available) return;
      setState(() => _photo = photo);
      try { await widget.session.seen(widget.story.id); } catch (_) { /* Best effort. */ }
    } catch (_) {
      if (mounted) setState(() => _error = 'عکس در دسترس نیست.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _disposeAudio(AudioPlayer? player, StreamSubscription<void>? completion) async {
    try { await completion?.cancel(); } catch (_) {}
    if (player == null) return;
    try { await player.dispose(); } catch (_) {}
  }

  void _stopAudio({bool rebuild = true}) {
    _audioRevision++;
    final player = _player;
    final completion = _completion;
    _player = null;
    _completion = null;
    final changed = _playing || _audioBusy;
    _playing = false;
    _audioBusy = false;
    if (changed && rebuild && mounted) setState(() {});
    unawaited(_disposeAudio(player, completion));
  }

  Future<void> _toggleAudio() async {
    if (_playing || _audioBusy) { _stopAudio(); return; }
    final revision = ++_audioRevision;
    setState(() => _audioBusy = true);
    try {
      final bytes = await widget.session.media(widget.story.id, 'music');
      if (!mounted || revision != _audioRevision || !_available) return;
      final player = AudioPlayer();
      _player = player;
      _completion = player.onPlayerComplete.listen((_) {
        if (mounted && revision == _audioRevision) _stopAudio();
      });
      await player.play(BytesSource(bytes, mimeType: 'audio/mpeg'));
      if (mounted && revision == _audioRevision && _available) setState(() => _playing = true);
    } catch (_) {
      if (mounted && revision == _audioRevision) {
        _stopAudio();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('پخش موسیقی ممکن نشد.')));
      }
    } finally {
      if (mounted && revision == _audioRevision) setState(() => _audioBusy = false);
    }
  }

  Future<void> _delete() async {
    _stopAudio();
    final confirmed = await showDialog<bool>(context: context, builder: (context) =>
      Directionality(textDirection: TextDirection.rtl, child: AlertDialog(title: const Text('حذف استوری؟'),
        content: const Text('این استوری دیگر در دسترس بینندگانش نخواهد بود.'), actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حذف')),
        ])));
    if (confirmed != true || !mounted || !_available) return;
    setState(() => _deleting = true);
    try {
      await widget.session.delete(widget.story.id);
      if (mounted) widget.removed();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('حذف استوری ممکن نشد.')));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    ApiClient.tenantChanges.removeListener(_validate);
    WidgetsBinding.instance.removeObserver(this);
    _stopAudio(rebuild: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    return Theme(data: ThemeData.dark(), child: Scaffold(backgroundColor: Colors.black,
      appBar: AppBar(title: Text(_available ? widget.story.author : 'قاب مدرسه'), actions: [
        if (_available && photo != null && widget.story.hasMusic)
          IconButton(onPressed: _deleting ? null : _toggleAudio,
            tooltip: _playing || _audioBusy ? 'قطع صدا' : 'پخش موسیقی',
            icon: Icon(_playing ? Icons.volume_up : Icons.volume_off)),
        if (_available && widget.story.canDelete)
          IconButton(onPressed: _deleting ? null : _delete,
            tooltip: 'حذف استوری', icon: const Icon(Icons.delete_outline)),
      ]),
      body: SafeArea(child: Column(children: [
        Expanded(child: Center(child: !_available ? const Text('استوری دیگر در دسترس نیست.') :
          photo != null ? _PrivateImage(bytes: photo, fit: BoxFit.contain) :
          _loading ? const CircularProgressIndicator() : Text(_error ?? 'عکس در دسترس نیست.'))),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          TextButton(onPressed: _deleting ? null : widget.previous, child: const Text('قاب قبلی')),
          TextButton(onPressed: _deleting ? null : widget.next, child: const Text('قاب بعدی')),
        ]),
      ]))));
  }
}
