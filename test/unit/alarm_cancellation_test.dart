import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proximity_alarm/core/constants/app_constants.dart';
import 'package:proximity_alarm/services/alarm_service.dart';

class _Player extends Fake implements AudioPlayer {
  Completer<void>? releaseModeGate;
  int plays = 0;

  @override
  Future<void> stop() async {}

  @override
  Future<void> setReleaseMode(ReleaseMode mode) async {
    final gate = releaseModeGate;
    releaseModeGate = null;
    await gate?.future;
  }

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> play(
    Source source, {
    double? volume,
    double? balance,
    AudioContext? ctx,
    Duration? position,
    PlayerMode? mode,
  }) async {
    plays++;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  late _Player player;
  late AlarmService service;
  Completer<bool>? capabilityGate;
  late int vibrations;
  late int capabilityChecks;

  Future<void> setup(WidgetTester tester) async {
    capabilityGate = null;
    vibrations = 0;
    capabilityChecks = 0;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('vibration'), (
      call,
    ) async {
      switch (call.method) {
        case 'hasCustomVibrationsSupport':
          capabilityChecks++;
          final gate = capabilityGate;
          return gate == null ? true : await gate.future;
        case 'vibrate':
          vibrations++;
          return null;
        case 'cancel':
          return null;
        default:
          throw MissingPluginException(call.method);
      }
    });
    player = _Player();
    service = AlarmService(audioPlayer: player, hasVibrator: () async => true);
    addTearDown(service.dispose);
    await tester.pump();
  }

  Future<void> start({bool vibration = false}) => service.startAlarm(
    soundId: AppConstants.soundRadar,
    vibrationEnabled: vibration,
    volumeEscalation: false,
    maxDurationMinutes: 0,
  );

  testWidgets(
    'stop before audio startup blocks late playback and allows replay',
    (tester) async {
      await setup(tester);
      final gate = player.releaseModeGate = Completer<void>();
      final pending = service.startAlarm(
        soundId: AppConstants.soundRadar,
        vibrationEnabled: true,
        maxDurationMinutes: 1,
        onAutoDismiss: () => fail('A cancelled alarm must not auto-dismiss'),
      );
      await tester.pump();
      await service.stopAlarm();
      gate.complete();
      await pending;
      try {
        expect(player.plays, 0);
        expect(vibrations, 0);
        expect(service.isAlarmPlaying, isFalse);
        await tester.pump(const Duration(minutes: 2));
        await start();
        expect(player.plays, 1);
        expect(service.isAlarmPlaying, isTrue);
      } finally {
        await service.stopAlarm();
      }
    },
  );

  testWidgets('a late setup failure cannot start fallback audio after stop', (
    tester,
  ) async {
    await setup(tester);
    final gate = player.releaseModeGate = Completer<void>();
    final pending = start();
    await tester.pump();
    await service.stopAlarm();
    await start();
    gate.completeError(PlatformException(code: 'synthetic_audio_error'));
    await pending;
    try {
      expect(player.plays, 1);
      expect(service.isAlarmPlaying, isTrue);
    } finally {
      await service.stopAlarm();
    }
  });

  testWidgets(
    'stop while checking vibration capability blocks late vibration',
    (tester) async {
      await setup(tester);
      final gate = capabilityGate = Completer<bool>();
      final pending = start(vibration: true);
      await tester.pump();
      expect(player.plays, 1);
      expect(capabilityChecks, 1);
      await service.stopAlarm();
      gate.complete(true);
      await pending;
      expect(vibrations, 0);
    },
  );
}
