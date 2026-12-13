import 'package:audioplayers/audioplayers.dart' show PlayerState;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../services/api_client.dart';
import '../../services/banner_service.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/app_header.dart';
import '../../widgets/banner_slot_widget.dart';
import '../support/support_screen.dart';
import 'podcast_player_service.dart';

/// پادکست
///
/// چیدمان:
/// هدر مدرسه + نوار متحرک ← ستون راست: پخش‌کننده (پخش/توقف/جابه‌جایی) و
/// فهرست اپیزودها ← ستون چپ: دایرهٔ «آرشیو» (اپیزودهای قدیمی‌تر از یک هفته
/// خودکار به آنجا می‌روند) و کادر اطلاعات اپیزود انتخاب‌شده ← بنر تبلیغاتی
/// پایین ← نوار پایین مشترک.
class PodcastScreen extends StatefulWidget {
  const PodcastScreen({super.key});

  @override
  State<PodcastScreen> createState() => _PodcastScreenState();
}

class _PodcastScreenState extends State<PodcastScreen> {
  /// اپیزودهای قدیمی‌تر از این مدت، خودکار به آرشیو منتقل می‌شوند.
  static const Duration _archiveAfter = Duration(days: 7);

  final PodcastPlayerService _player = PodcastPlayerService();
  final BannerService _bannerService = BannerService(ApiClient());

  bool _loading = true;
  String? _error;

  List<Map<String, dynamic>> _all = const <Map<String, dynamic>>[];

  /// اپیزود انتخاب‌شده در فهرست/اطلاعات.
  Map<String, dynamic>? _selected;

  Map<String, dynamic> _banners = const <String, dynamic>{};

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
    final data = await _bannerService.groupedBanners();
    if (!mounted) return;
    setState(() => _banners = data);
  }

  List<dynamic> _slot(String key) {
    final value = _banners[key];
    return value is List ? value : const <dynamic>[];
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await ApiClient.get('/api/v1/podcasts/');
      final rows = <Map<String, dynamic>>[];
      if (response is List) {
        for (final item in response) {
          if (item is Map) rows.add(Map<String, dynamic>.from(item));
        }
      } else if (response is Map && response['results'] is List) {
        for (final item in response['results'] as List) {
          if (item is Map) rows.add(Map<String, dynamic>.from(item));
        }
      }
      if (!mounted) return;
      setState(() {
        _all = rows;
        _selected = _active.isEmpty ? null : _active.first;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'دریافت پادکست‌ها ناموفق بود.';
      });
    }
  }

  String _absolute(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) return '';
    if (value.startsWith('http://') || value.startsWith('https://')) return value;
    final base = ApiClient.baseUrl;
    return value.startsWith('/') ? '$base$value' : '$base/$value';
  }

  String _audioUrl(Map<String, dynamic> item) {
    final raw = item['audio_file'] ?? item['audio'];
    return _absolute(raw?.toString());
  }

  DateTime? _publishedAt(Map<String, dynamic> item) {
    final raw = (item['created_at'] ?? item['published_at'] ?? '').toString();
    if (raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  /// اپیزودهای تازه (کمتر از یک هفته از انتشارشان گذشته است).
  List<Map<String, dynamic>> get _active {
    final now = DateTime.now();
    return _all.where((item) {
      final at = _publishedAt(item);
      if (at == null) return true;
      return now.difference(at) < _archiveAfter;
    }).toList(growable: false);
  }

  /// اپیزودهای آرشیوی (یک هفته یا بیشتر از انتشارشان گذشته است).
  List<Map<String, dynamic>> get _archived {
    final now = DateTime.now();
    return _all.where((item) {
      final at = _publishedAt(item);
      if (at == null) return false;
      return now.difference(at) >= _archiveAfter;
    }).toList(growable: false);
  }

  Future<void> _play(Map<String, dynamic> item) async {
    final url = _audioUrl(item);
    setState(() => _selected = item);
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('فایل صوتی این اپیزود موجود نیست.')),
      );
      return;
    }
    await _player.playPodcast(url, item['title']?.toString() ?? '');
  }

  Future<void> _stop() async {
    await _player.stop();
  }

  Future<void> _seek(Duration target) async {
    await _player.seek(target);
  }

  void _openArchive() {
    final rows = _archived;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Container(
          constraints: const BoxConstraints(maxHeight: 440),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(Icons.archive_outlined),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'آرشیو پادکست‌ها',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
              const Divider(height: 1),
              Expanded(
                child: rows.isEmpty
                    ? const Center(
                        child: Text('آرشیوی موجود نیست.'),
                      )
                    : ListView.separated(
                        itemCount: rows.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final item = rows[index];
                          return ListTile(
                            dense: true,
                            leading: const Icon(Icons.podcasts_outlined),
                            title: Text(
                              item['title']?.toString() ?? 'بدون عنوان',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(_dateLabel(item)),
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              _play(item);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _dateLabel(Map<String, dynamic> item) {
    final at = _publishedAt(item);
    if (at == null) return '';
    String two(int v) => v.toString().padLeft(2, '0');
    return '${at.year}/${two(at.month)}/${two(at.day)}';
  }

  String _durationLabel(Map<String, dynamic> item) {
    final seconds =
        int.tryParse(item['duration_seconds']?.toString() ?? '') ?? 0;
    if (seconds <= 0) return '';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final active = _active;

    return Scaffold(
      backgroundColor:
          isDark ? theme.scaffoldBackgroundColor : const Color(0xFFF5F6F8),
      appBar: SchoolHeader(
        title: 'پادکست',
        onSupportTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const SupportScreen()),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                await _load();
                await _loadBanners();
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: <Widget>[
                  if (_error != null)
                    _InfoCard(text: _error!)
                  else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        // ستون چپ: آرشیو + اطلاعات اپیزود
                        SizedBox(
                          width: 108,
                          child: Column(
                            children: <Widget>[
                              _ArchiveCircle(
                                count: _archived.length,
                                onTap: _openArchive,
                              ),
                              const SizedBox(height: 12),
                              _EpisodeInfoBox(
                                item: _selected,
                                dateLabel: _selected == null
                                    ? ''
                                    : _dateLabel(_selected!),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        // ستون راست: پخش‌کننده + فهرست
                        Expanded(
                          child: Column(
                            children: <Widget>[
                              _PlayerCard(
                                player: _player,
                                title: _selected?['title']?.toString() ??
                                    'اپیزودی انتخاب نشده',
                                speaker:
                                    _selected?['speaker']?.toString() ?? '',
                                coverUrl: _absolute(
                                  _selected?['cover_image']?.toString(),
                                ),
                                onPlay: _selected == null
                                    ? null
                                    : () => _play(_selected!),
                                onStop: _stop,
                                onSeek: _seek,
                              ),
                              const SizedBox(height: 12),
                              if (active.isEmpty)
                                const _InfoCard(
                                  text: 'اپیزود تازه‌ای موجود نیست.',
                                )
                              else
                                ...active.map(
                                  (item) => Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: _EpisodeTile(
                                      item: item,
                                      durationLabel: _durationLabel(item),
                                      isPlaying: _player.currentAudioUrl ==
                                              _audioUrl(item) &&
                                          _player.playerState ==
                                              PlayerState.playing,
                                      isSelected:
                                          _selected?['id'] == item['id'],
                                      onTap: () => _play(item),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 16),
                  // بنر تبلیغاتی پایین
                  BannerSlotWidget(
                    slot: 'rectangle_1',
                    slides: _slot('rectangle_1'),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: 4,
        onTap: (_) => Navigator.of(context).maybePop(),
      ),
    );
  }
}

/// دایرهٔ آرشیو در ستون چپ.
class _ArchiveCircle extends StatelessWidget {
  const _ArchiveCircle({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Ink(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: <Color>[primary, primary.withOpacity(0.7)],
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: primary.withOpacity(0.28),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              const Icon(Icons.archive_outlined, color: Colors.white, size: 26),
              const SizedBox(height: 2),
              const Text(
                'آرشیو',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (count > 0)
                Text(
                  '$count اپیزود',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 9.5,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// کادر اطلاعات اپیزود انتخاب‌شده.
class _EpisodeInfoBox extends StatelessWidget {
  const _EpisodeInfoBox({required this.item, required this.dateLabel});

  final Map<String, dynamic>? item;
  final String dateLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final speaker = (item?['speaker']?.toString() ?? '').trim();
    final description = (item?['description']?.toString() ?? '').trim();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? theme.colorScheme.surface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'اطلاعات اپیزود',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          if (item == null)
            const Text('اپیزودی انتخاب نشده است.', style: TextStyle(fontSize: 10))
          else ...<Widget>[
            if (speaker.isNotEmpty) ...<Widget>[
              Text(
                speaker,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
            ],
            if (dateLabel.isNotEmpty)
              Text(
                dateLabel,
                style: TextStyle(
                  fontSize: 9.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            if (description.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                description,
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 9.5, height: 1.6),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// کارت پخش‌کننده: پخش/توقف + نوار جابه‌جایی.
class _PlayerCard extends StatelessWidget {
  const _PlayerCard({
    required this.player,
    required this.title,
    required this.speaker,
    required this.coverUrl,
    required this.onPlay,
    required this.onStop,
    required this.onSeek,
  });

  final PodcastPlayerService player;
  final String title;
  final String speaker;
  final String coverUrl;
  final VoidCallback? onPlay;
  final Future<void> Function() onStop;
  final Future<void> Function(Duration) onSeek;

  String _fmt(Duration d) {
    final total = d.inSeconds;
    final m = total ~/ 60;
    final s = total % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isPlaying = player.playerState == PlayerState.playing;
    final duration = player.duration;
    final position = player.position;
    final maxMs = duration.inMilliseconds > 0
        ? duration.inMilliseconds.toDouble()
        : 1.0;
    final valueMs = position.inMilliseconds.clamp(0, maxMs.toInt()).toDouble();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? theme.colorScheme.surface : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 46,
                  height: 46,
                  child: coverUrl.isEmpty
                      ? Container(
                          color: theme.colorScheme.primary.withOpacity(0.12),
                          child: Icon(Icons.podcasts,
                              color: theme.colorScheme.primary, size: 22),
                        )
                      : CachedNetworkImage(
                          imageUrl: coverUrl,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => Icon(
                            Icons.podcasts,
                            color: theme.colorScheme.primary,
                            size: 22,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (speaker.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        speaker,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
            ),
            child: Slider(
              min: 0,
              max: maxMs,
              value: valueMs,
              onChanged: duration.inMilliseconds > 0
                  ? (value) => onSeek(Duration(milliseconds: value.round()))
                  : null,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(_fmt(position), style: const TextStyle(fontSize: 9.5)),
                Text(_fmt(duration), style: const TextStyle(fontSize: 9.5)),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              IconButton(
                onPressed: onPlay,
                iconSize: 34,
                icon: Icon(
                  isPlaying
                      ? Icons.pause_circle_filled_rounded
                      : Icons.play_circle_fill_rounded,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => onStop(),
                iconSize: 26,
                icon: const Icon(Icons.stop_circle_outlined),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// ردیف یک اپیزود در فهرست.
class _EpisodeTile extends StatelessWidget {
  const _EpisodeTile({
    required this.item,
    required this.durationLabel,
    required this.isPlaying,
    required this.isSelected,
    required this.onTap,
  });

  final Map<String, dynamic> item;
  final String durationLabel;
  final bool isPlaying;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final speaker = (item['speaker']?.toString() ?? '').trim();
    return Material(
      color: isDark ? theme.colorScheme.surface : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? theme.colorScheme.primary
                  : (isDark ? Colors.white12 : const Color(0xFFE8EDF3)),
            ),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                isPlaying
                    ? Icons.graphic_eq_rounded
                    : Icons.play_arrow_rounded,
                size: 20,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item['title']?.toString() ?? 'بدون عنوان',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (speaker.isNotEmpty)
                      Text(
                        speaker,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9.5,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (durationLabel.isNotEmpty)
                Text(
                  durationLabel,
                  style: TextStyle(
                    fontSize: 9.5,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withOpacity(0.4)),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
