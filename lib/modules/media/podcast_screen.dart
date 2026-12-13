import 'package:audioplayers/audioplayers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../services/api_client.dart';
import '../../widgets/shell_router.dart';
import 'podcast_player_service.dart';

/// صفحهٔ «پادکست».
///
/// فهرست پادکست‌های منتشرشدهٔ همان مدرسه از `/api/v1/podcasts/` خوانده
/// می‌شود و پخش صدا با [PodcastPlayerService] انجام می‌گیرد؛ بنابراین
/// وقتی از صفحه خارج می‌شوید صدا قطع می‌شود و هیچ منبعی نشت نمی‌کند.
class PodcastScreen extends StatefulWidget {
  const PodcastScreen({super.key});

  @override
  State<PodcastScreen> createState() => _PodcastScreenState();
}

class _PodcastScreenState extends State<PodcastScreen> {
  final PodcastPlayerService _player = PodcastPlayerService();

  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _items = const <Map<String, dynamic>>[];

  @override
  void initState() {
    super.initState();
    _player.addListener(_onPlayerChanged);
    _load();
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
      if (!mounted) return;
      setState(() {
        _items = raw.whereType<Map>().map((Map item) {
          final int seconds =
              int.tryParse((item['duration_seconds'] ?? 0).toString()) ?? 0;
          return <String, dynamic>{
            'id': item['id'],
            'title': (item['title'] ?? 'بدون عنوان').toString(),
            'speaker': (item['speaker'] ?? '').toString(),
            'description': (item['description'] ?? '').toString(),
            'audio': (item['audio_file'] ?? item['audio'] ?? '').toString(),
            'cover': (item['cover_image'] ?? '').toString(),
            'duration': seconds,
          };
        }).toList(growable: false);
        _isLoading = false;
        _error = null;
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

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: ShellRouter.subpageAppBar(context, 'پادکست'),
      backgroundColor: ShellRouter.pageBackground(context, theme),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ListView(children: <Widget>[
                    const SizedBox(height: 120),
                    Center(
                        child: Text(_error!,
                            style: TextStyle(color: theme.hintColor))),
                  ])
                : _items.isEmpty
                    ? ListView(children: <Widget>[
                        const SizedBox(height: 120),
                        Center(
                          child: Text('هنوز پادکستی منتشر نشده است.',
                              style: TextStyle(color: theme.hintColor)),
                        ),
                      ])
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                        itemCount: _items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (BuildContext context, int index) {
                          final Map<String, dynamic> item = _items[index];
                          final String url =
                              (item['audio'] ?? '').toString();
                          final bool isCurrent =
                              _player.currentAudioUrl == url;
                          final bool isPlaying = isCurrent &&
                              _player.playerState == PlayerState.playing;
                          return _PodcastCard(
                            item: item,
                            isCurrent: isCurrent,
                            isPlaying: isPlaying,
                            clock: _clock,
                            position: isCurrent ? _player.position : null,
                            duration: isCurrent && _player.duration.inSeconds > 0
                                ? _player.duration
                                : null,
                            onTap: () => _toggle(item),
                          );
                        },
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
    final String cover = (item['cover'] ?? '').toString();
    final String speaker = (item['speaker'] ?? '').toString();
    final String description = (item['description'] ?? '').toString();
    final int seconds = int.tryParse((item['duration'] ?? 0).toString()) ?? 0;

    final double progress = (duration != null &&
            duration!.inMilliseconds > 0 &&
            position != null)
        ? (position!.inMilliseconds / duration!.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCurrent
              ? theme.colorScheme.primary.withOpacity(0.55)
              : (theme.brightness == Brightness.dark
                  ? Colors.white12
                  : Colors.black12),
        ),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 62,
                  height: 62,
                  child: cover.isEmpty
                      ? Container(
                          color: theme.colorScheme.primary.withOpacity(0.12),
                          child: Icon(Icons.podcasts_outlined,
                              color: theme.colorScheme.primary),
                        )
                      : CachedNetworkImage(
                          imageUrl: cover,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: theme.colorScheme.primary.withOpacity(0.12),
                          ),
                          errorWidget: (_, __, ___) => Container(
                            color: theme.colorScheme.primary.withOpacity(0.12),
                            child: Icon(Icons.podcasts_outlined,
                                color: theme.colorScheme.primary),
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
                      (item['title'] ?? '').toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13.5,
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
                backgroundColor:
                    theme.colorScheme.primary.withOpacity(0.15),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
