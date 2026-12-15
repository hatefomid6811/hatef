import 'package:audioplayers/audioplayers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../services/api_client.dart';
import '../../services/banner_service.dart';
import '../../widgets/banner_slot_widget.dart';
import '../../widgets/shell_router.dart';
import 'podcast_player_service.dart';

/// صفحهٔ «پادکست».
///
/// - سربرگ/نوار ناوبری: از ShellRouter (داخل شل، خودِ شل می‌سازد).
/// - پخش‌کنندهٔ بالا-راست + کادر اطلاعات چپ، هم‌زمان با انتخاب به‌روز می‌شوند.
/// - آیتم‌های قدیمی‌تر از ۷ روز به آرشیو منتقل می‌شوند و حذف نمی‌شوند.
/// - بنر تبلیغاتی rectangle_1 بالای نوار ناوبری.
class PodcastScreen extends StatefulWidget {
  const PodcastScreen({super.key});

  @override
  State<PodcastScreen> createState() => _PodcastScreenState();
}

class _PodcastScreenState extends State<PodcastScreen> {
  final PodcastPlayerService _player = PodcastPlayerService();
  final BannerService _bannerService = BannerService(ApiClient());

  bool _isLoading = true;
  bool _loadingBanners = true;
  String? _error;
  List<Map<String, dynamic>> _active = const <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _archive = const <Map<String, dynamic>>[];
  Map<String, dynamic>? _selected;
  bool _showArchive = false;
  Map<String, dynamic> _banners = <String, dynamic>{};

  @override
  void initState() {
    super.initState();
    _player.addListener(_onPlayerChanged);
    _load();
    _loadBanners();
  }

  @override
  void dispose() {
    _player.removeListener(_onPlayerChanged);
    _player.dispose();
    super.dispose();
  }

  void _onPlayerChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadBanners() async {
    try {
      final Map<String, dynamic> data = await _bannerService.groupedBanners();
      if (!mounted) return;
      setState(() {
        _banners = data;
        _loadingBanners = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingBanners = false);
    }
  }

  List<dynamic> _slot(String key) {
    final dynamic value = _banners[key];
    return value is List ? value : const <dynamic>[];
  }

  Future<void> _load() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final dynamic response = await ApiClient.get('/api/v1/podcasts/');
      final List<dynamic> raw;
      if (response is List) {
        raw = response;
      } else if (response is Map && response['results'] is List) {
        raw = response['results'] as List<dynamic>;
      } else {
        raw = const <dynamic>[];
      }

      final DateTime now = DateTime.now();
      final List<Map<String, dynamic>> active = <Map<String, dynamic>>[];
      final List<Map<String, dynamic>> archive = <Map<String, dynamic>>[];

      for (final Map item in raw.whereType<Map>()) {
        final int seconds =
            int.tryParse((item['duration_seconds'] ?? 0).toString()) ?? 0;
        final DateTime? createdAt =
            DateTime.tryParse((item['created_at'] ?? '').toString());
        final Map<String, dynamic> podcast = <String, dynamic>{
          'id': item['id'],
          'title': (item['title'] ?? 'بدون عنوان').toString(),
          'speaker': (item['speaker'] ?? '').toString(),
          'description': (item['description'] ?? '').toString(),
          'audio': (item['audio_file'] ?? item['audio'] ?? '').toString(),
          'cover': (item['cover_image'] ?? '').toString(),
          'duration': seconds,
          'createdAt': createdAt,
        };
        final bool isArchived =
            createdAt != null && now.difference(createdAt).inDays >= 7;
        if (isArchived) {
          archive.add(podcast);
        } else {
          active.add(podcast);
        }
      }

      if (!mounted) return;
      setState(() {
        _active = active;
        _archive = archive;
        _isLoading = false;
        _error = null;
        if (_selected == null) {
          if (active.isNotEmpty) {
            _selected = active.first;
          } else if (archive.isNotEmpty) {
            _selected = archive.first;
          }
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'دریافت فهرست پادکست‌ها انجام نشد.';
      });
    }
  }

  Future<void> _toggle(Map<String, dynamic> item) async {
    setState(() => _selected = item);
    final String url = (item['audio'] ?? '').toString();
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('فایل صوتی این پادکست موجود نیست.')),
      );
      return;
    }
    if (_player.currentAudioUrl == url &&
        _player.playerState == PlayerState.playing) {
      await _player.stop();
      return;
    }
    await _player.playPodcast(url, (item['title'] ?? '').toString());
  }

  String _clock(int seconds) {
    final int m = seconds ~/ 60;
    final int s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  String _date(DateTime? value) {
    if (value == null) return '—';
    final String m = value.month.toString().padLeft(2, '0');
    final String d = value.day.toString().padLeft(2, '0');
    return '${value.year}/$m/$d';
  }

  bool _isCurrent(Map<String, dynamic> item) =>
      _player.currentAudioUrl == (item['audio'] ?? '').toString();

  bool _isPlaying(Map<String, dynamic> item) =>
      _isCurrent(item) && _player.playerState == PlayerState.playing;

  @override
  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<Map<String, dynamic>> list = _showArchive ? _archive : _active;

    return Scaffold(
      appBar: ShellRouter.subpageAppBar(context, 'پادکست'),
      backgroundColor: ShellRouter.pageBackground(context, theme),
      body: Column(
        children: <Widget>[
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await Future.wait(<Future<void>>[_load(), _loadBanners()]);
              },
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                      children: <Widget>[
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 12, color: theme.hintColor),
                            ),
                          ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(flex: 7, child: _playerColumn(list)),
                            const SizedBox(width: 10),
                            Expanded(flex: 3, child: _sideColumn()),
                          ],
                        ),
                      ],
                    ),
            ),
          ),
          if (!_loadingBanners && _slot('rectangle_1').isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
              child: BannerSlotWidget(
                slot: 'rectangle_1',
                slides: _slot('rectangle_1'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _playerColumn(List<Map<String, dynamic>> list) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _PlayerCard(
          item: _selected,
          isPlaying: _selected != null && _isPlaying(_selected!),
          position: _player.position,
          duration: _player.duration,
          clock: _clock,
          onBack: () => Navigator.of(context).maybePop(),
          onPrev: () => _step(-1, list),
          onNext: () => _step(1, list),
          onTap: _selected == null ? null : () => _toggle(_selected!),
          onSeek: (double value) {
            final int total = _player.duration.inMilliseconds;
            if (total <= 0) return;
            _player.seek(Duration(milliseconds: (value * total).round()));
          },
        ),
        const SizedBox(height: 12),
        _EpisodesHeader(
          onSpeed: (double value) => _player.setSpeed(value),
          title: _showArchive ? 'آرشیو پادکست' : 'قسمت‌های پادکست',
          count: list.length,
        ),
        const SizedBox(height: 8),
        if (list.isEmpty)
          const _PlaceholderList(count: 3)
        else
          ...list.map(
            (Map<String, dynamic> item) => _PodcastCard(
              item: item,
              isCurrent: _isCurrent(item),
              isPlaying: _isPlaying(item),
              clock: _clock,
              position: _isCurrent(item) ? _player.position : null,
              duration: _isCurrent(item) && _player.duration.inSeconds > 0
                  ? _player.duration
                  : null,
              onTap: () => _toggle(item),
            ),
          ),
      ],
    );
  }

  void _step(int delta, List<Map<String, dynamic>> list) {
    if (list.isEmpty) return;
    int index = -1;
    if (_selected != null) {
      index = list.indexWhere(
        (Map<String, dynamic> e) => e['id'] == _selected!['id'],
      );
    }
    int next = index + delta;
    if (next < 0) next = list.length - 1;
    if (next >= list.length) next = 0;
    _toggle(list[next]);
  }

  Widget _sideColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _CoverCircle(
          item: _selected,
          count: _archive.length,
          active: _showArchive,
          onTap: () => setState(() => _showArchive = !_showArchive),
        ),
        const SizedBox(height: 10),
        _InfoCard(item: _selected, clock: _clock, date: _date),
      ],
    );
  }
}

class _PlayerCard extends StatelessWidget {
  const _PlayerCard({
    required this.item,
    required this.isPlaying,
    required this.position,
    required this.duration,
    required this.clock,
    required this.onTap,
    required this.onBack,
    required this.onPrev,
    required this.onNext,
    required this.onSeek,
  });

  final Map<String, dynamic>? item;
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final String Function(int seconds) clock;
  final VoidCallback? onTap;
  final VoidCallback onBack;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final ValueChanged<double> onSeek;

  @override
  Widget build(BuildContext context) {
    final int total = duration.inSeconds;
    final int pos = total <= 0 ? 0 : position.inSeconds.clamp(0, total).toInt();
    final double progress =
        total <= 0 ? 0.0 : (pos / total).clamp(0.0, 1.0).toDouble();
    final String title = (item?['title'] ?? 'پادکست هاتف').toString();
    final String speaker = (item?['speaker'] ?? '').toString();

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFFEDF4FC), Color(0xFFD9E7F8)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFC7DBF1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              InkWell(
                onTap: onBack,
                borderRadius: BorderRadius.circular(20),
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(Icons.arrow_back,
                      size: 20, color: Color(0xFF1F3A63)),
                ),
              ),
              const Spacer(),
              const Text(
                'پادکست',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1F3A63),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            height: 104,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.6),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: <Widget>[
                Expanded(child: _WaveBars(active: isPlaying)),
                Container(
                  width: 78,
                  height: 78,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[Color(0xFF9CC0E6), Color(0xFF3F6FA8)],
                    ),
                  ),
                  child: const Icon(Icons.headphones,
                      size: 40, color: Colors.white),
                ),
                Expanded(child: _WaveBars(active: isPlaying)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1F3A63),
            ),
          ),
          if (speaker.isNotEmpty)
            Text(
              speaker,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Color(0xFF6B7F99)),
            ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: <Widget>[
              IconButton(
                onPressed: onNext,
                icon: const Icon(Icons.skip_next,
                    size: 26, color: Color(0xFF1F3A63)),
                tooltip: 'بعدی',
              ),
              InkWell(
                onTap: onTap,
                customBorder: const CircleBorder(),
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF2F5C9E),
                  ),
                  child: Icon(
                    isPlaying ? Icons.pause : Icons.play_arrow,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),
              IconButton(
                onPressed: onPrev,
                icon: const Icon(Icons.skip_previous,
                    size: 26, color: Color(0xFF1F3A63)),
                tooltip: 'قبلی',
              ),
            ],
          ),
          Row(
            children: <Widget>[
              Text(clock(pos),
                  style: const TextStyle(
                      fontSize: 10, color: Color(0xFF6B7F99))),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 6),
                    overlayShape:
                        const RoundSliderOverlayShape(overlayRadius: 12),
                    activeTrackColor: const Color(0xFF2F5C9E),
                    inactiveTrackColor: const Color(0xFFC7DBF1),
                    thumbColor: const Color(0xFF2F5C9E),
                  ),
                  child: Slider(value: progress, onChanged: onSeek),
                ),
              ),
              Text(clock(total),
                  style: const TextStyle(
                      fontSize: 10, color: Color(0xFF6B7F99))),
            ],
          ),
        ],
      ),
    );
  }
}

class _WaveBars extends StatefulWidget {
  const _WaveBars({required this.active});

  final bool active;

  @override
  State<_WaveBars> createState() => _WaveBarsState();
}

class _WaveBarsState extends State<_WaveBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List<Widget>.generate(9, (int index) {
            final double t = (_controller.value + index / 9) % 1.0;
            final double height = widget.active
                ? 10 + 26 * (t < 0.5 ? t * 2 : (1 - t) * 2)
                : 12 + (index % 3) * 6;
            return Container(
              width: 3,
              height: height,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                color: const Color(0xFF7FA8D9),
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        );
      },
    );
  }
}

class _CoverCircle extends StatelessWidget {
  const _CoverCircle({
    required this.item,
    required this.count,
    required this.active,
    required this.onTap,
  });

  final Map<String, dynamic>? item;
  final int count;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Object? rawCover = item == null ? null : item!['cover'];
    final String cover = rawCover is String ? rawCover.trim() : '';
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: <Widget>[
          Container(
            width: 128,
            height: 128,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: <Color>[Color(0xFF2E5C9A), Color(0xFF1F3A63)],
              ),
              border: Border.all(
                color: active ? const Color(0xFF4C8DFF) : const Color(0xFFE2E8F0),
                width: active ? 3 : 2,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: const Color(0x2E1F3A63),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipOval(
              child: cover.isEmpty
                  ? const Center(
                      child: Icon(Icons.podcasts,
                          size: 44, color: Colors.white70),
                    )
                  : Image.network(
                      cover,
                      fit: BoxFit.cover,
                      errorBuilder: (BuildContext context, Object error,
                              StackTrace? stackTrace) =>
                          const Center(
                        child: Icon(Icons.podcasts,
                            size: 44, color: Colors.white70),
                      ),
                    ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                '$count قسمت',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1F3A63),
                ),
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -8),
            child: Text(
              active ? 'آرشیو پادکست' : 'همه پادکست‌ها',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFF6B7F99),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.item,
    required this.clock,
    required this.date,
  });

  final Map<String, dynamic>? item;
  final String Function(int seconds) clock;
  final String Function(DateTime? value) date;

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic>? data = item;
    final String rawTitle = (data?['title'] as String?)?.trim() ?? '';
    final String title = rawTitle.isEmpty ? 'پادکست هتف' : rawTitle;
    final String speaker = (data?['speaker'] as String?)?.trim() ?? '';
    final String description =
        (data?['description'] as String?)?.trim() ?? '';
    final int seconds = (data?['duration'] as num?)?.toInt() ?? 0;
    final DateTime? created = data?['createdAt'] as DateTime?;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1F3A63),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          _InfoRow(
            icon: Icons.person_outline,
            text: speaker.isEmpty ? 'گوینده هتف' : speaker,
          ),
          const SizedBox(height: 8),
          _InfoRow(
            icon: Icons.access_time,
            text: seconds > 0 ? clock(seconds) : '--:--',
          ),
          const SizedBox(height: 8),
          _InfoRow(
            icon: Icons.calendar_today_outlined,
            text: created == null ? '—' : date(created),
          ),
          if (description.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            const Divider(height: 1, color: Color(0xFFEDF1F7)),
            const SizedBox(height: 10),
            Text(
              description,
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.8,
                color: Color(0xFF6B7F99),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 14, color: const Color(0xFF9AAABF)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF6B7F99),
            ),
          ),
        ),
      ],
    );
  }
}

class _EpisodesHeader extends StatefulWidget {
  const _EpisodesHeader({
    required this.title,
    required this.count,
    required this.onSpeed,
  });

  final String title;
  final int count;
  final ValueChanged<double> onSpeed;

  @override
  State<_EpisodesHeader> createState() => _EpisodesHeaderState();
}

class _EpisodesHeaderState extends State<_EpisodesHeader> {
  static const List<double> _speeds = <double>[0.75, 1.0, 1.25, 1.5, 2.0];
  double _speed = 1.0;
  bool _saved = false;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            widget.title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1F3A63),
            ),
          ),
        ),
        PopupMenuButton<double>(
          initialValue: _speed,
          onSelected: (double value) {
            setState(() => _speed = value);
            widget.onSpeed(value);
          },
          itemBuilder: (BuildContext context) => _speeds
              .map((double value) => PopupMenuItem<double>(
                    value: value,
                    child:
                        Text('${value}x', style: const TextStyle(fontSize: 12)),
                  ))
              .toList(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: <Widget>[
                const Icon(Icons.keyboard_arrow_down,
                    size: 16, color: Color(0xFF6B7F99)),
                const SizedBox(width: 2),
                Text(
                  'سرعت پخش ${_speed}x',
                  style: const TextStyle(
                      fontSize: 10, color: Color(0xFF1F3A63)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        InkWell(
          onTap: () => setState(() => _saved = !_saved),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Icon(
              _saved ? Icons.bookmark : Icons.bookmark_border,
              size: 16,
              color: const Color(0xFF1F3A63),
            ),
          ),
        ),
      ],
    );
  }
}

class _PodcastCard extends StatelessWidget {
  const _PodcastCard({
    required this.item,
    required this.isCurrent,
    required this.isPlaying,
    required this.clock,
    required this.position,
    required this.duration,
    required this.onTap,
  });

  final Map<String, dynamic> item;
  final bool isCurrent;
  final bool isPlaying;
  final String Function(int seconds) clock;
  final Duration? position;
  final Duration? duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String title = (item['title'] ?? 'بدون عنوان').toString();
    final String speaker = (item['speaker'] ?? '').toString();
    final int total = (item['duration'] ?? 0) as int;
    final double progress = (isCurrent &&
            duration != null &&
            duration!.inSeconds > 0 &&
            position != null)
        ? (position!.inSeconds / duration!.inSeconds)
            .clamp(0.0, 1.0)
            .toDouble()
        : 0.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isCurrent
                    ? const Color(0xFF9CC0E6)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCurrent
                        ? const Color(0xFF2F5C9E)
                        : const Color(0xFFF1F5FA),
                  ),
                  child: Icon(
                    isPlaying ? Icons.pause : Icons.play_arrow,
                    size: 20,
                    color:
                        isCurrent ? Colors.white : const Color(0xFF2F5C9E),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1F3A63),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        speaker.isEmpty
                            ? clock(total)
                            : '$speaker • ${clock(total)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 10, color: Color(0xFF8A97A8)),
                      ),
                      if (isCurrent) ...<Widget>[
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 3,
                            backgroundColor: const Color(0xFFE2E8F0),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFF2F5C9E)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFF1F5FA),
                  ),
                  child: const Icon(Icons.mic_none,
                      size: 18, color: Color(0xFF6B7F99)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const String kPodcastDefaultCover =
    'https://placehold.co/600x600/22335c/ffffff?text=Podcast';

String podcastCoverOf(Map<String, dynamic>? item) {
  final String c = (item == null ? '' : (item['cover'] ?? '')).toString().trim();
  return c.isEmpty ? kPodcastDefaultCover : c;
}

/// ردیف‌های پیش‌فرض؛ فقط وقتی نمایش داده می‌شود که هیچ پادکست واقعی نباشد.
class _PlaceholderList extends StatelessWidget {
  const _PlaceholderList({this.count = 3});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List<Widget>.generate(count, (int index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFF1F5FA),
                ),
                child: const Icon(Icons.play_arrow,
                    size: 20, color: Color(0xFF9AA8BA)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      height: 10,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDF1F6),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 8,
                      width: 120,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F6FA),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFF1F5FA),
                ),
                child: const Icon(Icons.mic_none,
                    size: 18, color: Color(0xFF9AA8BA)),
              ),
            ],
          ),
        );
      }),
    );
  }
}
