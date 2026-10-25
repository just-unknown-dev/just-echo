// Test doubles for plugins, so screens that use audio render in tests.
// ignore_for_file: avoid_implementing_value_types

import 'package:audioplayers_platform_interface/audioplayers_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAudioplayers implements AudioplayersPlatformInterface {
  @override
  Stream<AudioEvent> getEventStream(String playerId) => const Stream.empty();

  @override
  Future<int?> getDuration(String playerId) async => null;

  @override
  Future<int?> getCurrentPosition(String playerId) async => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class FakeGlobalAudioplayers implements GlobalAudioplayersPlatformInterface {
  @override
  Stream<GlobalAudioEvent> getGlobalEventStream() => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

/// Replaces audio and text-to-speech plugins with no-op fakes.
void installPluginFakes() {
  AudioplayersPlatformInterface.instance = FakeAudioplayers();
  GlobalAudioplayersPlatformInterface.instance = FakeGlobalAudioplayers();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (call) async => 1);
}
