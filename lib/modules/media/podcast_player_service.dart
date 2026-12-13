import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';


class PodcastPlayerService extends ChangeNotifier {
  final AudioPlayer _audioPlayer = AudioPlayer();
  
  StreamSubscription<PlayerState>? _stateSubscription;
  StreamSubscription<Duration>? _durationSubscription;
  StreamSubscription<Duration>? _positionSubscription;

  PlayerState playerState = PlayerState.stopped;
  Duration duration = Duration.zero;
  Duration position = Duration.zero;
  String? currentAudioUrl;
  String? currentTitle;

  PodcastPlayerService() {
    _initListeners();
  }

  void _initListeners() {
    _stateSubscription = _audioPlayer.onPlayerStateChanged.listen((state) {
      playerState = state;
      notifyListeners();
    });

    _durationSubscription = _audioPlayer.onDurationChanged.listen((newDuration) {
      duration = newDuration;
      notifyListeners();
    });

    _positionSubscription = _audioPlayer.onPositionChanged.listen((newPosition) {
      position = newPosition;
      notifyListeners();
    });
  }

  Future<void> playPodcast(String url, String title) async {
    if (currentAudioUrl == url && playerState == PlayerState.playing) {
      await _audioPlayer.pause();
      return;
    }

    currentAudioUrl = url;
    currentTitle = title;
    await _audioPlayer.stop();
    await _audioPlayer.play(UrlSource(url));
    notifyListeners();
  }

  Future<void> seek(Duration target) async {
    await _audioPlayer.seek(target);
    position = target;
    notifyListeners();
  }

  Future<void> stop() async {
    await _audioPlayer.stop();
    playerState = PlayerState.stopped;
    notifyListeners();
  }

  @override
  void dispose() {
    // لغو صریح لیسنرها جهت جلوگیری از Memory Leak
    _stateSubscription?.cancel();
    _durationSubscription?.cancel();
    _positionSubscription?.cancel();
    
    _audioPlayer.dispose();
    super.dispose();
  }
}
