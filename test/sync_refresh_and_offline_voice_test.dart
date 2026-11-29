import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travmate/features/settings/settings_sheet.dart';
import 'package:travmate/features/shell/pocko_main_shell.dart';
import 'package:travmate/services/speech/offline_speech_pack.dart';

import 'test_helpers.dart';

void main() {
  testWidgets('Every tab can be pulled down to refresh from the group', (
    tester,
  ) async {
    await pumpPocko(tester, const PockoMainShell(), scaffold: false);
    expect(find.byKey(const ValueKey('pull_to_refresh')), findsOneWidget);
    for (final tab in ['Expenses', 'Matcher', 'Settle']) {
      await tester.tap(find.text(tab));
      await settle(tester, 400);
      expect(
        find.byKey(const ValueKey('pull_to_refresh')),
        findsWidgets,
        reason: '$tab has pull-to-refresh',
      );
    }
  });

  group('Offline voice tile', () {
    const channel = MethodChannel('com.hybridtrip.ai/inference');
    final calls = <String>[];
    var installed = false;

    setUp(() {
      calls.clear();
      installed = false;
      OfflineSpeechPack.isAndroid = () => true;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call.method);
            if (call.method == 'offlineSpeechStatus') {
              return {'available': true, 'installed': installed};
            }
            if (call.method == 'downloadOfflineSpeech') {
              installed = true;
              return {'started': true, 'state': 'downloading'};
            }
            return null;
          });
    });

    tearDown(() {
      OfflineSpeechPack.isAndroid = () => false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    testWidgets('missing model offers Download, then reads Ready', (
      tester,
    ) async {
      await pumpPocko(tester, const OfflineVoiceTile());
      await settle(tester, 300);
      expect(find.text('Offline voice (English)'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('download_offline_voice_button')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey('download_offline_voice_button')),
      );
      await settle(tester, 1500);
      expect(calls, contains('downloadOfflineSpeech'));
      expect(find.textContaining('works in Airplane Mode'), findsOneWidget);
    });

    testWidgets('hidden where there is no on-device recognizer', (
      tester,
    ) async {
      OfflineSpeechPack.isAndroid = () => false;
      await pumpPocko(tester, const OfflineVoiceTile());
      await settle(tester, 300);
      expect(find.text('Offline voice (English)'), findsNothing);
    });
  });
}
