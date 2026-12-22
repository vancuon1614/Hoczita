import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/supabase_service.dart';
import '../utils/sudoku_generator.dart';

enum MultiplayerMode { solo, randomQueue, privateRoom }

enum MatchState { idle, searching, inLobby, countdown, playing, finished }

class OpponentPlayer {
  final String id;
  final String name;
  final bool isBot;
  int cellsFilled;
  int totalToFill;
  int errorCount;
  bool isFinished;

  OpponentPlayer({
    required this.id,
    required this.name,
    this.isBot = false,
    this.cellsFilled = 0,
    required this.totalToFill,
    this.errorCount = 0,
    this.isFinished = false,
  });

  double get progressPercent =>
      totalToFill == 0 ? 0 : (cellsFilled / totalToFill).clamp(0.0, 1.0);
}

class SudokuMultiplayerService extends ChangeNotifier {
  final SupabaseService _db = SupabaseService.instance;
  final Random _rand = Random();
  SudokuMultiplayerService({this.channelFactory});
  final SudokuMatchChannel Function(String topic)? channelFactory;
  final String _sessionId =
      '${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(1 << 30)}';
  Timer? _announceTimer;
  Timer? _roomTimeout;
  int _generation = 0;
  String? _peer;
  String? errorMessage;
  String get _name => _db.isOfflineDemoMode
      ? 'Người chơi'
      : (_db.client.auth.currentUser?.email?.split('@')[0] ?? 'Người chơi');
  int get searchSecondsRemaining => (15 - searchSecondsElapsed).clamp(0, 15);

  SudokuMatchChannel _channel(String topic) =>
      channelFactory?.call(topic) ??
      SupabaseSudokuMatchChannel(_db.client.channel(topic));

  MultiplayerMode mode = MultiplayerMode.solo;
  MatchState state = MatchState.idle;

  SudokuDifficulty selectedDifficulty = SudokuDifficulty.medium;
  SudokuPuzzle? currentPuzzle;
  OpponentPlayer? opponent;

  String? roomCode;
  bool isHost = false;

  Timer? _searchTimeoutTimer;
  int searchSecondsElapsed = 0;
  Timer? _botSimTimer;
  Timer? _countdownTimer;
  int countdownSeconds = 3;

  SudokuMatchChannel? _realtimeChannel;

  static const List<String> _botNames = [
    'Bảo Nam ⚡',
    'Khánh Linh 🌸',
    'Minh Triết 🧠',
    'Hải Đăng 🚀',
    'Quỳnh Anh ✨',
    'Đức Huy 🎯',
    'Gia Hân 🌟',
    'Hoàng Long 🔥',
  ];

  /// Bắt đầu tìm trận tự động (Random Queue)
  void startQuickMatch(SudokuDifficulty difficulty) {
    cancelMatch();
    mode = MultiplayerMode.randomQueue;
    selectedDifficulty = difficulty;
    state = MatchState.searching;
    searchSecondsElapsed = 0;
    opponent = null;
    notifyListeners();

    _searchTimeoutTimer?.cancel();
    _searchTimeoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      searchSecondsElapsed++;
      notifyListeners();

      // Sau 15 giây không có người -> tự động ghép với Bot ảo
      if (searchSecondsElapsed >= 15) {
        _searchTimeoutTimer?.cancel();
        _pairWithVirtualBot();
      }
    });

    // Thử ghép cặp online qua Supabase Realtime nếu online
    _connectOnlineMatchmaking();
  }

  void _connectOnlineMatchmaking() {
    if (_db.isOfflineDemoMode && channelFactory == null) return;
    _connect('sudoku_matchmaking_${selectedDifficulty.name}', quick: true);
  }

  void _fail(String message) {
    cancelMatch();
    errorMessage = message;
    notifyListeners();
  }

  void _connect(String topic, {required bool quick}) {
    final generation = _generation;
    bool current() => generation == _generation;
    try {
      final channel = _channel(topic);
      _realtimeChannel = channel;
      channel.on('hello', (payload) {
        if (!current() || payload['session'] == _sessionId) return;
        final sender = payload['session'];
        if (sender is! String) return;
        if (state != MatchState.searching && state != MatchState.inLobby) {
          return;
        }
        if (quick && _sessionId.compareTo(sender) > 0) return;
        if (!quick && !isHost) return;
        if (_peer != null && _peer != sender) return;
        _peer = sender;
        isHost = true;
        opponent = OpponentPlayer(
          id: sender,
          name: payload['name'] as String? ?? 'Người chơi',
          totalToFill: 81,
        );
        currentPuzzle ??= SudokuGenerator.generate(selectedDifficulty);
        _sendOffer();
      });
      channel.on('offer', (payload) {
        if (!current() ||
            payload['to'] != _sessionId ||
            payload['session'] == _sessionId) {
          return;
        }
        if (state != MatchState.searching &&
            state != MatchState.inLobby &&
            state != MatchState.countdown) {
          return;
        }
        if (!quick && isHost) return;
        if (_peer != null && _peer != payload['session']) return;
        try {
          final difficulty = SudokuDifficulty.values.byName(
            payload['difficulty'] as String,
          );
          if (quick && difficulty != selectedDifficulty) return;
          List<List<int>> board(dynamic value) => (value as List)
              .map(
                (row) =>
                    (row as List).map((cell) => (cell as num).toInt()).toList(),
              )
              .toList();
          final initial = board(payload['initial']);
          final solution = board(payload['solution']);
          if (initial.length != 9 ||
              solution.length != 9 ||
              [...initial, ...solution].any((row) => row.length != 9)) {
            return;
          }
          selectedDifficulty = difficulty;
          currentPuzzle = SudokuPuzzle(
            initialBoard: initial,
            solution: solution,
            difficulty: difficulty,
          );
          _peer = payload['session'] as String;
          isHost = false;
          opponent = OpponentPlayer(
            id: _peer!,
            name: payload['name'] as String? ?? 'Người chơi',
            totalToFill: 81 - currentPuzzle!.clueCount,
          );
          _send('ready', {'to': _peer});
          _searchTimeoutTimer?.cancel();
          _announceTimer?.cancel();
          // Keep waiting for the host to confirm that ready was received.
          _announceTimer = Timer.periodic(
            const Duration(seconds: 1),
            (_) => _send('ready', {'to': _peer}),
          );
        } catch (e) {
          _fail('Không đọc được đề từ chủ phòng. Bạn hãy thử ghép lại.');
        }
      });
      channel.on('ready', (payload) {
        if (!current() ||
            !isHost ||
            payload['to'] != _sessionId ||
            payload['session'] != _peer) {
          return;
        }
        _send('begin', {'to': _peer});
        if (state == MatchState.searching || state == MatchState.inLobby) {
          _searchTimeoutTimer?.cancel();
          _roomTimeout?.cancel();
          opponent!.totalToFill = 81 - currentPuzzle!.clueCount;
          _startCountdown();
        }
      });
      channel.on('begin', (payload) {
        if (!current() ||
            isHost ||
            payload['to'] != _sessionId ||
            payload['session'] != _peer) {
          return;
        }
        _roomTimeout?.cancel();
        _announceTimer?.cancel();
        if (state == MatchState.searching || state == MatchState.inLobby) {
          _startCountdown();
        }
      });
      channel.on('player_progress', (payload) {
        if (!current() ||
            payload['session'] != _peer ||
            payload['to'] != _sessionId ||
            opponent == null) {
          return;
        }
        opponent!.cellsFilled =
            ((payload['filled_count'] as num?)?.toInt() ?? 0).clamp(
              0,
              opponent!.totalToFill,
            );
        opponent!.errorCount = (payload['errors_count'] as num?)?.toInt() ?? 0;
        opponent!.isFinished = payload['is_finished'] == true;
        notifyListeners();
      });
      channel.subscribe((status) {
        if (!current()) return;
        if (status == RealtimeSubscribeStatus.subscribed) {
          void announce() {
            if (state != MatchState.searching && state != MatchState.inLobby) {
              return;
            }
            if (isHost && _peer != null) {
              _sendOffer();
            } else {
              _send('hello', {});
            }
          }

          announce();
          _announceTimer?.cancel();
          _announceTimer = Timer.periodic(
            const Duration(seconds: 1),
            (_) => announce(),
          );
        } else if (status == RealtimeSubscribeStatus.channelError ||
            status == RealtimeSubscribeStatus.timedOut) {
          _fail('Không kết nối được phòng. Kiểm tra mạng rồi thử lại.');
        }
      });
      _roomTimeout = Timer(const Duration(seconds: 30), () {
        if (current() &&
            (state == MatchState.inLobby || state == MatchState.searching)) {
          _fail(
            'Chưa kết nối được người chơi. Kiểm tra mã phòng và mạng rồi thử lại.',
          );
        }
      });
    } catch (e) {
      _fail('Không kết nối được phòng. Kiểm tra mạng rồi thử lại.');
    }
  }

  void _send(String event, Map<String, dynamic> payload) {
    final generation = _generation;
    _realtimeChannel
        ?.send(event, {...payload, 'session': _sessionId, 'name': _name})
        .catchError((Object error) {
          if (generation == _generation) {
            _fail('Mất kết nối phòng. Bạn hãy thử lại.');
          }
        });
  }

  void _sendOffer() {
    _send('offer', {
      'to': _peer,
      'difficulty': selectedDifficulty.name,
      'initial': currentPuzzle!.initialBoard,
      'solution': currentPuzzle!.solution,
    });
  }

  /// Ghép với Bot ảo thông minh
  void _pairWithVirtualBot() {
    _generation++;
    _announceTimer?.cancel();
    _roomTimeout?.cancel();
    _realtimeChannel?.close();
    _realtimeChannel = null;
    final botName = _botNames[_rand.nextInt(_botNames.length)];
    final puzzle = SudokuGenerator.generate(selectedDifficulty);
    currentPuzzle = puzzle;
    final totalToFill = 81 - puzzle.clueCount;

    opponent = OpponentPlayer(
      id: 'bot_${_rand.nextInt(9999)}',
      name: botName,
      isBot: true,
      totalToFill: totalToFill,
    );

    _startCountdown();
  }

  void _startCountdown() {
    state = MatchState.countdown;
    countdownSeconds = 3;
    notifyListeners();

    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      countdownSeconds--;
      if (countdownSeconds <= 0) {
        timer.cancel();
        _startPlaying();
      } else {
        notifyListeners();
      }
    });
  }

  void _startPlaying() {
    state = MatchState.playing;
    notifyListeners();

    if (opponent?.isBot == true) {
      _startBotSimulation();
    }
  }

  /// Mô phỏng tốc độ điền số ngẫu nhiên theo thời gian thực của Bot
  void _startBotSimulation() {
    _botSimTimer?.cancel();
    if (opponent == null || currentPuzzle == null) return;

    // Tốc độ bot điền số phụ thuộc độ khó (3.5s - 6.5s mỗi ô)
    final baseSeconds = switch (selectedDifficulty) {
      SudokuDifficulty.easy => 3.5,
      SudokuDifficulty.medium => 4.5,
      SudokuDifficulty.hard => 6.0,
    };

    void scheduleNextFill() {
      if (state != MatchState.playing ||
          opponent == null ||
          opponent!.isFinished) {
        return;
      }

      final jitter = (_rand.nextDouble() * 2.0) - 1.0; // -1.0s đến +1.0s
      final duration = Duration(
        milliseconds: ((baseSeconds + jitter) * 1000).round().clamp(
          2000,
          10000,
        ),
      );

      _botSimTimer = Timer(duration, () {
        if (state != MatchState.playing ||
            opponent == null ||
            opponent!.isFinished) {
          return;
        }

        opponent!.cellsFilled++;
        if (opponent!.cellsFilled >= opponent!.totalToFill) {
          opponent!.cellsFilled = opponent!.totalToFill;
          opponent!.isFinished = true;
          notifyListeners();
        } else {
          notifyListeners();
          scheduleNextFill();
        }
      });
    }

    scheduleNextFill();
  }

  /// Báo cáo tiến độ của người chơi hiện tại
  void updatePlayerProgress(int filledCount, int errorsCount, bool finished) {
    if (state != MatchState.playing) return;

    // Bắn broadcast cho đối thủ nếu online
    if (mode != MultiplayerMode.solo &&
        opponent?.isBot == false &&
        _realtimeChannel != null) {
      try {
        _send('player_progress', {
          'to': _peer,
          'filled_count': filledCount,
          'errors_count': errorsCount,
          'is_finished': finished,
        });
      } catch (e) {
        debugPrint('Error broadcasting progress: $e');
      }
    }

    if (finished) {
      state = MatchState.finished;
      _botSimTimer?.cancel();
      notifyListeners();
    }
  }

  /// Tạo phòng riêng (Private Room)
  void createPrivateRoom(SudokuDifficulty difficulty) {
    cancelMatch();
    mode = MultiplayerMode.privateRoom;
    selectedDifficulty = difficulty;
    isHost = true;
    roomCode = _generateRoomCode();
    state = MatchState.inLobby;
    opponent = null;
    currentPuzzle = SudokuGenerator.generate(difficulty);
    notifyListeners();

    _listenToPrivateRoom(roomCode!);
  }

  /// Tham gia phòng riêng qua mã PIN
  void joinPrivateRoom(String code) {
    cancelMatch();
    mode = MultiplayerMode.privateRoom;
    isHost = false;
    roomCode = code.toUpperCase().trim();
    state = MatchState.inLobby;
    opponent = null;
    notifyListeners();

    _listenToPrivateRoom(roomCode!);
  }

  void _listenToPrivateRoom(String code) {
    if (_db.isOfflineDemoMode && channelFactory == null) {
      _fail('Phòng bạn bè cần kết nối mạng và tài khoản đăng nhập.');
      return;
    }
    _connect('sudoku_room_$code', quick: false);
  }

  static String _generateRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = Random();
    return 'SK${List.generate(4, (_) => chars[rand.nextInt(chars.length)]).join()}';
  }

  void cancelMatch() {
    _generation++;
    _peer = null;
    errorMessage = null;
    _announceTimer?.cancel();
    _roomTimeout?.cancel();
    _searchTimeoutTimer?.cancel();
    _botSimTimer?.cancel();
    _countdownTimer?.cancel();
    try {
      _realtimeChannel?.close();
      _realtimeChannel = null;
    } catch (_) {}
    state = MatchState.idle;
    isHost = false;
    roomCode = null;
    opponent = null;
    currentPuzzle = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _generation++;
    _peer = null;
    errorMessage = null;
    _announceTimer?.cancel();
    _roomTimeout?.cancel();
    _searchTimeoutTimer?.cancel();
    _botSimTimer?.cancel();
    _countdownTimer?.cancel();
    try {
      _realtimeChannel?.close();
      _realtimeChannel = null;
    } catch (_) {}
    super.dispose();
  }
}

/// Narrow transport boundary so two independent devices can be tested together.
abstract class SudokuMatchChannel {
  void on(String event, void Function(Map<String, dynamic>) callback);
  void subscribe(void Function(RealtimeSubscribeStatus) callback);
  Future<void> send(String event, Map<String, dynamic> payload);
  void close();
}

class SupabaseSudokuMatchChannel implements SudokuMatchChannel {
  SupabaseSudokuMatchChannel(this.channel);
  final RealtimeChannel channel;
  @override
  void on(String event, void Function(Map<String, dynamic>) callback) =>
      channel.onBroadcast(event: event, callback: callback);
  @override
  void subscribe(void Function(RealtimeSubscribeStatus) callback) =>
      channel.subscribe((status, [error]) => callback(status));
  @override
  Future<void> send(String event, Map<String, dynamic> payload) async {
    final response = await channel.sendBroadcastMessage(
      event: event,
      payload: payload,
    );
    if (response != ChannelResponse.ok) {
      throw StateError('Realtime send failed');
    }
  }

  @override
  void close() {
    unawaited(channel.unsubscribe());
  }
}
