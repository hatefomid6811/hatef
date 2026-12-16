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
                            Expanded(
                              flex: 5,
                              child: _PlayerCard(
                                item: _selected,
                                isPlaying: _selected != null &&
                                    _isPlaying(_selected!),
                                position: _player.position,
                                duration: _player.duration,
                                clock: _clock,
                                onTap: _selected == null
                                    ? null
                                    : () => _toggle(_selected!),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 4,
                              child: _InfoCard(
                                item: _selected,
                                clock: _clock,
                                date: _date,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: _TabChip(
                                      label: 'فعال (${_active.length})',
                                      selected: !_showArchive,
                                      onTap: () =>
                                          setState(() => _showArchive = false),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _TabChip(
                                      label: 'آرشیو (${_archive.length})',
                                      selected: _showArchive,
                                      onTap: () =>
                                          setState(() => _showArchive = true),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            _ArchiveCircle(
                              count: _archive.length,
                              selected: _showArchive,
                              onTap: () =>
                                  setState(() => _showArchive = !_showArchive),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ...(list.isEmpty
                            ? <Widget>[const _PlaceholderList(count: 3)]
                            : list
                                .map((Map<String, dynamic> item) => _PodcastCard(
                                      item: item,
                                      isCurrent: _isCurrent(item),
                                      isPlaying: _isPlaying(item),
                                      clock: _clock,
                                      position: _isCurrent(item)
                                          ? _player.position
                                          : null,
                                      duration: _isCurrent(item) &&
                                              _player.duration.inSeconds > 0
                                          ? _player.duration
                                          : null,
                                      onTap: () => _toggle(item),
                                    ))
                                .toList()),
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
}

class _PlayerCard extends StatelessWidget {
  const _PlayerCard({
    required this.item,
    required this.isPlaying,
    required this.position,
    required this.duration,
    required this.clock,
    required this.onTap,
  });

  final Map<String, dynamic>? item;
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final String Function(int) clock;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Map<String, dynamic>? data = item;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.brightness == Brightness.dark
              ? Colors.white12
              : Colors.black12,
        ),
      ),
      child: data == null
          ? SizedBox(
              height: 108,
              child: Center(
                child: Text('پادکستی انتخاب نشده',
                    style: TextStyle(fontSize: 11.5, color: theme.hintColor)),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        width: 46,
                        height: 46,
                        child: (data['cover'] ?? '').toString().isEmpty
                            ? Container(
                                color: theme.colorScheme.primary
                                    .withOpacity(0.12),
                                child: Icon(Icons.podcasts_outlined,
                                    color: theme.colorScheme.primary),
                              )
                            : CachedNetworkImage(
                                imageUrl: podcastCoverOf(data),
                                fit: BoxFit.cover,
                                errorWidget: (_, __, ___) => Icon(
                                    Icons.podcasts_outlined,
                                    color: theme.colorScheme.primary),
                              ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        (data['title'] ?? '').toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            height: 1.6),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: onTap,
                      iconSize: 34,
                      color: theme.colorScheme.primary,
                      icon: Icon(isPlaying
                          ? Icons.pause_circle_filled
                          : Icons.play_circle_fill),
                      tooltip: isPlaying ? 'توقف' : 'پخش',
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: duration.inSeconds > 0
                              ? (position.inSeconds / duration.inSeconds)
                                  .clamp(0.0, 1.0)
                              : 0.0,
                          minHeight: 4,
                          backgroundColor:
                              theme.colorScheme.primary.withOpacity(0.15),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${clock(position.inSeconds)} / ${clock(duration.inSeconds)}',
                      style: TextStyle(fontSize: 10, color: theme.hintColor),
                    ),
                  ],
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
  final String Function(int) clock;
  final String Function(DateTime?) date;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Map<String, dynamic>? data = item;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.brightness == Brightness.dark
              ? Colors.white12
              : Colors.black12,
        ),
      ),
      child: data == null
          ? SizedBox(
              height: 108,
              child: Center(
                child: Text('اطلاعات آیتم',
                    style: TextStyle(fontSize: 11.5, color: theme.hintColor)),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  (data['title'] ?? '').toString(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      height: 1.6),
                ),
                const SizedBox(height: 4),
                if ((data['speaker'] ?? '').toString().isNotEmpty)
                  Text(
                    'گوینده: ${data['speaker']}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: theme.hintColor),
                  ),
                const SizedBox(height: 2),
                Text(
                  'مدت: ${clock((data['duration'] ?? 0) as int)}',
                  style: TextStyle(fontSize: 10.5, color: theme.hintColor),
                ),
                const SizedBox(height: 2),
                Text(
                  'تاریخ: ${date(data['createdAt'] as DateTime?)}',
                  style: TextStyle(fontSize: 10.5, color: theme.hintColor),
                ),
                if ((data['description'] ?? '').toString().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    data['description'].toString(),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 10.5, height: 1.7, color: theme.hintColor),
                  ),
                ],
              ],
            ),
    );
  }
}


class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Material(
      color: selected
          ? theme.colorScheme.primary
          : theme.colorScheme.primary.withOpacity(0.10),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: selected
                    ? theme.colorScheme.onPrimary
                    : theme.colorScheme.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ArchiveCircle extends StatelessWidget {
  const _ArchiveCircle({
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(40),
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected
              ? theme.colorScheme.primary
              : theme.colorScheme.primary.withOpacity(0.10),
          border: Border.all(
            color: theme.colorScheme.primary.withOpacity(0.35),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              Icons.archive_outlined,
              size: 17,
              color: selected
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.primary,
            ),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: selected
                    ? theme.colorScheme.onPrimary
                    : theme.colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PodcastCard extends StatelessWidget {
  const _PodcastCard({
    required this.item,
    required this.isCurrent,
    required this.isPlaying,
    required this.clock,
    required this.onTap,
    this.position,
    this.duration,
  });

  final Map<String, dynamic> item;
  final bool isCurrent;
  final bool isPlaying;
  final String Function(int) clock;
  final VoidCallback onTap;
  final Duration? position;
  final Duration? duration;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String speaker = (item['speaker'] ?? '').toString();
    final String description = (item['description'] ?? '').toString();
    final int seconds = (item['duration'] ?? 0) as int;
    final double progress = (isCurrent &&
            duration != null &&
            duration!.inSeconds > 0 &&
            position != null)
        ? (position!.inSeconds / duration!.inSeconds).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 10, 6, 10),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCurrent
              ? theme.colorScheme.primary.withOpacity(0.55)
              : (theme.brightness == Brightness.dark
                  ? Colors.white12
                  : Colors.black12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: (item['cover'] ?? '').toString().isEmpty
                      ? Container(
                          color: theme.colorScheme.primary.withOpacity(0.12),
                          child: Icon(Icons.podcasts_outlined,
                              color: theme.colorScheme.primary),
                        )
                      : CachedNetworkImage(
                          imageUrl: podcastCoverOf(item),
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => Icon(
                              Icons.podcasts_outlined,
                              color: theme.colorScheme.primary),
                        ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      (item['title'] ?? '').toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          height: 1.6),
                    ),
                    if (speaker.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 3),
                      Text('گوینده: $speaker',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 11, color: theme.hintColor)),
                    ],
                    if (seconds > 0) ...<Widget>[
                      const SizedBox(height: 3),
                      Text('مدت: ${clock(seconds)}',
                          style: TextStyle(
                              fontSize: 11, color: theme.hintColor)),
                    ],
                  ],
                ),
              ),
              IconButton(
                onPressed: onTap,
                iconSize: 34,
                color: theme.colorScheme.primary,
                icon: Icon(isPlaying
                    ? Icons.pause_circle_filled
                    : Icons.play_circle_fill),
                tooltip: isPlaying ? 'توقف' : 'پخش',
              ),
            ],
          ),
          if (description.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 11.5, height: 1.7, color: theme.hintColor),
              ),
            ),
          ],
          if (isCurrent) ...<Widget>[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 4,
                backgroundColor: theme.colorScheme.primary.withOpacity(0.15),
              ),
            ),
          ],
        ],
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
    final ThemeData theme = Theme.of(context);
    final Color muted = theme.colorScheme.onSurface.withOpacity(0.45);
    return Column(
      children: List<Widget>.generate(count, (int i) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withOpacity(0.05),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.colorScheme.outline.withOpacity(0.25)),
          ),
          child: Row(
            children: <Widget>[
              Icon(Icons.mic_none_rounded, color: muted, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  i == 0
                      ? 'قسمت اول پادکست — به‌زودی منتشر می‌شود'
                      : 'قسمت ${i + 1} — در انتظار بارگذاری',
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                ),
              ),
              Icon(Icons.play_circle_outline_rounded, color: muted, size: 26),
            ],
          ),
        );
      }),
    );
  }
}
