import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// State of Android's on-device speech model (the one dictation uses in
/// Airplane Mode). Samsung keyboard "Voice input" packs are a different engine.
class OfflineSpeechStatus {
  /// The phone has an on-device recognizer at all (Android 12+).
  final bool available;

  /// The English model is installed: offline voice works.
  final bool installed;

  /// The system queued the download (often waits for Wi-Fi).
  final bool pending;

  /// The phone could not say (Android 12, or the query failed).
  final bool unknown;

  /// `downloading`, `scheduled`, `done`, `error` or empty.
  final String downloadState;
  final int progress;
  final String error;

  const OfflineSpeechStatus({
    required this.available,
    this.installed = false,
    this.pending = false,
    this.unknown = false,
    this.downloadState = '',
    this.progress = 0,
    this.error = '',
  });

  static const unsupported = OfflineSpeechStatus(available: false);

  bool get downloading => downloadState == 'downloading';
  bool get scheduled => downloadState == 'scheduled' || pending;
  bool get ready => installed || downloadState == 'done';

  factory OfflineSpeechStatus.fromMap(Map<Object?, Object?> m) =>
      OfflineSpeechStatus(
        available: m['available'] == true,
        installed: m['installed'] == true,
        pending: m['pending'] == true,
        unknown: m['unknown'] == true,
        downloadState: (m['downloadState'] as String?) ?? '',
        progress: (m['progress'] as int?) ?? 0,
        error: (m['error'] as String?) ?? '',
      );
}

/// Checks and downloads the offline English speech model on Android.
class OfflineSpeechPack {
  OfflineSpeechPack._();

  static const MethodChannel _channel = MethodChannel(
    'com.hybridtrip.ai/inference',
  );
  static const String locale = 'en-US';

  /// Replace in tests.
  @visibleForTesting
  static bool Function() isAndroid = () =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<OfflineSpeechStatus> status() async {
    if (!isAndroid()) return OfflineSpeechStatus.unsupported;
    try {
      final m = await _channel.invokeMapMethod<Object?, Object?>(
        'offlineSpeechStatus',
        {'locale': locale},
      );
      return m == null
          ? OfflineSpeechStatus.unsupported
          : OfflineSpeechStatus.fromMap(m);
    } catch (e) {
      debugPrint('[OfflineSpeech] status failed: $e');
      return OfflineSpeechStatus.unsupported;
    }
  }

  /// Starts the download. Returns an error message, or `null` when started.
  static Future<String?> download() async {
    if (!isAndroid()) return 'Offline voice download is an Android feature';
    try {
      await _channel.invokeMapMethod<Object?, Object?>(
        'downloadOfflineSpeech',
        {'locale': locale},
      );
      return null;
    } on PlatformException catch (e) {
      return e.message ?? e.code;
    } catch (e) {
      return '$e';
    }
  }
}
