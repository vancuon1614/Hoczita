import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/supabase_service.dart';
import '../../chat/services/chat_scope_guard.dart';
import '../models/math_evaluation.dart';
import 'custom_flashcard_service.dart';

typedef MathRemoteEvaluator =
    Future<Map<String, dynamic>> Function(String rawText, String studentWork);

class MathEvaluationService {
  MathEvaluationService({
    this.remoteEvaluator,
    this.userIdProvider,
    this.offlineProvider,
  });
  static final instance = MathEvaluationService();
  final MathRemoteEvaluator? remoteEvaluator;
  final String Function()? userIdProvider;
  final bool Function()? offlineProvider;
  final _pending = <String, Future<MathEvaluation>>{};

  static const scopeFeedback =
      'Chức năng này chỉ đánh giá bài Toán tiểu học lớp 1–5. Bạn hãy kiểm tra lại đề bài và nội dung bài làm.';

  String _userId() {
    if (userIdProvider != null) return userIdProvider!();
    final db = SupabaseService.instance;
    if (db.isOfflineDemoMode) return 'demo_student';
    try {
      return db.client.auth.currentUser?.id ?? 'guest';
    } catch (_) {
      return 'guest';
    }
  }

  static String _fold(String value) {
    var result = value.toLowerCase();
    const accents = {
      'a': 'áàảãạăắằẳẵặâấầẩẫậ',
      'e': 'éèẻẽẹêếềểễệ',
      'i': 'íìỉĩị',
      'o': 'óòỏõọôốồổỗộơớờởỡợ',
      'u': 'úùủũụưứừửữự',
      'y': 'ýỳỷỹỵ',
      'd': 'đ',
    };
    for (final entry in accents.entries) {
      result = result.replaceAll(RegExp('[${entry.value}]'), entry.key);
    }
    return result.replaceAll(RegExp(r'[\u0300-\u036f]'), '');
  }

  static bool isMathProblem(String text) {
    final folded = _fold(text);
    if (RegExp(
      r'\b(?:tieng anh|english|dich|translate|tu vung|phat am)\b',
    ).hasMatch(folded)) {
      return false;
    }
    return RegExp(
          r'\b(?:phep (?:cong|tru|nhan|chia)|phan so|so thap phan|chu vi|dien tich|hinh vuong|hinh chu nhat|hinh tron|hinh tam giac|so sanh|tim x|bang cuu chuong|so tu nhien|so chan|so le|don vi do)\b',
        ).hasMatch(folded) ||
        (RegExp(r'\d').hasMatch(folded) &&
            RegExp(
              r'[+*/:×÷<>=?…-]|\.{3}|\b(?:cong|tru|nhan|chia|tinh|co|moi|hoi|bao nhieu|dap so|has|have|how many)\b',
            ).hasMatch(folded));
  }

  Future<MathEvaluation> evaluate({
    required String rawText,
    required String studentWork,
  }) {
    final problem = rawText.trim();
    final work = studentWork.trim();
    if (problem.isEmpty || work.isEmpty) {
      return Future.error(const MathEvaluationException('empty_input'));
    }
    if (problem.length > 1200 || work.length > 1200) {
      return Future.error(const MathEvaluationException('input_too_long'));
    }
    if (ChatScopeGuard.classify(problem) == ChatScope.outOfScope ||
        ChatScopeGuard.classify(work) == ChatScope.outOfScope ||
        !isMathProblem(problem)) {
      return Future.value(
        const MathEvaluation(
          status: MathEvaluationStatus.outOfScope,
          feedback: scopeFeedback,
          source: 'local',
        ),
      );
    }
    final userId = _userId();
    final identity = jsonEncode([problem, work]);
    final pendingKey = jsonEncode([userId, identity]);
    return _pending.putIfAbsent(pendingKey, () {
      return _evaluate(problem, work, userId, identity).whenComplete(() {
        _pending.remove(pendingKey);
      });
    });
  }

  static MathEvaluation? evaluateLocal(String problem, String work) {
    final expected = CustomFlashcardService.suggestMathAnswer(problem);
    if (expected == null || work.contains('\n')) return null;
    var answer = work.trim();
    if (answer.contains('=') && answer != '=') {
      final equation = answer.split('=');
      String canonical(String value) => value
          .replaceAll(RegExp(r'\s+'), '')
          .replaceAll(RegExp('[xX×]'), '*')
          .replaceAll(RegExp('[÷:]'), '/');
      final question = problem.replaceFirst(RegExp(r'=\s*(?:\?|…)?\s*$'), '');
      if (equation.length != 2 ||
          canonical(question) != canonical(equation.first)) {
        return null;
      }
      answer = equation.last.trim();
    }
    final expectedNumber = BigInt.tryParse(expected);
    final actualNumber = BigInt.tryParse(answer);
    if (expectedNumber != null && actualNumber == null) return null;
    if (expectedNumber == null && !['<', '>', '='].contains(answer)) {
      return null;
    }
    final correct = expectedNumber != null
        ? actualNumber == expectedNumber
        : answer == expected;
    return MathEvaluation(
      status: correct
          ? MathEvaluationStatus.correct
          : MathEvaluationStatus.needsReview,
      isCorrect: correct,
      expectedAnswer: expected,
      source: 'local',
      feedback: correct
          ? 'Đáp số của bạn đúng với phép tính trong đề.'
          : 'Đáp số chưa khớp với phép tính trong đề. Bạn hãy kiểm tra lại từng bước.',
      hint: correct
          ? null
          : 'Hãy kiểm tra dấu phép tính và thứ tự thực hiện trước khi tính lại.',
    );
  }

  Future<MathEvaluation> _evaluate(
    String problem,
    String work,
    String userId,
    String identity,
  ) async {
    final local = evaluateLocal(problem, work);
    final prefs = await SharedPreferences.getInstance();
    if (_userId() != userId) {
      throw const MathEvaluationException('unauthorized');
    }
    // Non-cryptographic cache bucket; full identity comparison prevents collisions.
    var hash = 0x811c9dc5;
    for (final byte in utf8.encode(identity)) {
      hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
    }
    final key =
        'math_evaluation_v1:${Uri.encodeComponent(userId)}:${hash.toRadixString(16)}';
    try {
      final cached = jsonDecode(prefs.getString(key) ?? 'null');
      if (cached is Map &&
          cached['input'] == identity &&
          cached['result'] is Map) {
        return MathEvaluation.fromJson(
          Map<String, dynamic>.from(cached['result'] as Map),
        ).cached();
      }
    } catch (_) {
      /* A damaged cache is ignored. */
    }
    MathEvaluation result;
    if (local != null) {
      result = local;
    } else {
      if (offlineProvider?.call() ??
          SupabaseService.instance.isOfflineDemoMode) {
        throw const MathEvaluationException('offline');
      }
      Map<String, dynamic> data;
      try {
        if (remoteEvaluator != null) {
          data = await remoteEvaluator!(
            problem,
            work,
          ).timeout(const Duration(seconds: 30));
        } else {
          final response = await SupabaseService.instance.client.functions
              .invoke(
                'math-evaluate',
                body: {'rawText': problem, 'studentWork': work},
              )
              .timeout(const Duration(seconds: 30));
          if (response.status != 200 || response.data is! Map) {
            throw const MathEvaluationException('service_unavailable');
          }
          data = Map<String, dynamic>.from(response.data as Map);
        }
      } on FunctionException catch (error) {
        throw MathEvaluationException(switch (error.status) {
          401 => 'unauthorized',
          429 => 'quota_exceeded',
          413 => 'input_too_long',
          _ => 'service_unavailable',
        });
      } on TimeoutException {
        throw const MathEvaluationException('timeout');
      } catch (error) {
        if (error is MathEvaluationException) rethrow;
        throw const MathEvaluationException('service_unavailable');
      }
      try {
        result = MathEvaluation.fromJson({...data, 'source': 'ai'});
        if (ChatScopeGuard.classify(
              [
                result.feedback,
                result.expectedAnswer ?? '',
                result.hint ?? '',
              ].join('\n'),
            ) ==
            ChatScope.outOfScope) {
          throw const FormatException('Out-of-scope response');
        }
        if (result.status == MathEvaluationStatus.outOfScope) {
          return const MathEvaluation(
            status: MathEvaluationStatus.outOfScope,
            feedback: scopeFeedback,
            source: 'ai',
          );
        }
      } on FormatException {
        throw const MathEvaluationException('invalid_response');
      }
    }
    if (_userId() != userId) {
      throw const MathEvaluationException('unauthorized');
    }
    try {
      await prefs.setString(
        key,
        jsonEncode({'input': identity, 'result': result.toJson()}),
      );
    } catch (_) {
      /* A successful assessment remains usable if caching fails. */
    }
    return result;
  }
}
