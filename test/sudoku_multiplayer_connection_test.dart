import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/features/game/services/sudoku_multiplayer_service.dart';
import 'package:hoczita_app/features/game/utils/sudoku_generator.dart';

class Bus {
  final channels = <Wire>[];
  bool dropBegin = false;
  SudokuMatchChannel open(String topic) {
    final wire = Wire(this, topic);
    channels.add(wire);
    return wire;
  }
}

class Wire implements SudokuMatchChannel {
  Wire(this.bus, this.topic);
  final Bus bus;
  final String topic;
  bool closed = false;
  final handlers = <String, void Function(Map<String, dynamic>)>{};
  @override
  void on(String event, void Function(Map<String, dynamic>) callback) {
    handlers[event] = callback;
  }

  @override
  void subscribe(void Function(RealtimeSubscribeStatus) callback) {
    scheduleMicrotask(() => callback(RealtimeSubscribeStatus.subscribed));
  }

  @override
  Future<void> send(String event, Map<String, dynamic> payload) async {
    if (event == 'begin' && bus.dropBegin) {
      bus.dropBegin = false;
      return;
    }
    for (final wire in List<Wire>.from(bus.channels)) {
      if (wire != this && !wire.closed && wire.topic == topic) {
        scheduleMicrotask(() {
          if (!wire.closed) wire.handlers[event]?.call(payload);
        });
      }
    }
  }

  @override
  void close() {
    closed = true;
  }
}

void main() {
  setUp(() => SupabaseService.instance.enableOfflineDemoMode());
  for (final privateRoom in [false, true]) {
    testWidgets(
      'two clients connect with same puzzle, difficulty and live progress private=$privateRoom',
      (tester) async {
        final bus = Bus()..dropBegin = true;
        final host = SudokuMultiplayerService(channelFactory: bus.open);
        final guest = SudokuMultiplayerService(channelFactory: bus.open);
        if (privateRoom) {
          host.createPrivateRoom(SudokuDifficulty.easy);
          await tester.pump();
          guest.joinPrivateRoom(host.roomCode!);
        } else {
          host.startQuickMatch(SudokuDifficulty.easy);
          await tester.pump();
          guest.startQuickMatch(SudokuDifficulty.easy);
        }
        await tester.pump();
        for (var tick = 0; tick < 5; tick++) {
          await tester.pump(const Duration(seconds: 1));
        }
        expect(host.state, MatchState.playing);
        expect(guest.state, MatchState.playing);
        expect(
          guest.currentPuzzle!.initialBoard,
          host.currentPuzzle!.initialBoard,
        );
        expect(guest.currentPuzzle!.solution, host.currentPuzzle!.solution);
        expect(guest.selectedDifficulty, SudokuDifficulty.easy);
        expect(host.opponent!.isBot, isFalse);
        host.updatePlayerProgress(4, 1, false);
        await tester.pump();
        expect(guest.opponent!.cellsFilled, 4);
        expect(guest.opponent!.errorCount, 1);
        host.dispose();
        guest.dispose();
      },
    );
  }
  testWidgets('quick search counts down 15 seconds then bot starts after 3', (
    tester,
  ) async {
    final service = SudokuMultiplayerService();
    service.startQuickMatch(SudokuDifficulty.easy);
    expect(service.searchSecondsRemaining, 15);
    for (var tick = 0; tick < 1; tick++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(service.searchSecondsRemaining, 14);
    for (var tick = 0; tick < 14; tick++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(service.opponent!.isBot, isTrue);
    expect(service.state, MatchState.countdown);
    for (var tick = 0; tick < 3; tick++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(service.state, MatchState.playing);
    service.dispose();
  });
  testWidgets('missing room times out and cancel prevents late callbacks', (
    tester,
  ) async {
    final bus = Bus();
    final service = SudokuMultiplayerService(channelFactory: bus.open);
    service.joinPrivateRoom('SKXXXX');
    await tester.pump();
    for (var tick = 0; tick < 30; tick++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(service.state, MatchState.idle);
    expect(service.errorMessage, isNotNull);
    service.startQuickMatch(SudokuDifficulty.easy);
    service.cancelMatch();
    for (var tick = 0; tick < 31; tick++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(service.state, MatchState.idle);
    expect(service.opponent, isNull);
    service.dispose();
  });
}
