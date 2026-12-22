enum MathEvaluationStatus { correct, needsReview, uncertain, outOfScope }

class MathEvaluation {
  const MathEvaluation({
    required this.status,
    required this.feedback,
    required this.source,
    this.isCorrect,
    this.expectedAnswer,
    this.hint,
    this.fromCache = false,
  });

  final MathEvaluationStatus status;
  final bool? isCorrect;
  final String? expectedAnswer;
  final String feedback;
  final String? hint;
  final String source;
  final bool fromCache;

  MathEvaluation cached() => MathEvaluation(
    status: status,
    feedback: feedback,
    source: source,
    isCorrect: isCorrect,
    expectedAnswer: expectedAnswer,
    hint: hint,
    fromCache: true,
  );

  Map<String, dynamic> toJson() => {
    'status': switch (status) {
      MathEvaluationStatus.needsReview => 'needs_review',
      MathEvaluationStatus.outOfScope => 'out_of_scope',
      _ => status.name,
    },
    'isCorrect': isCorrect,
    'expectedAnswer': expectedAnswer,
    'feedback': feedback,
    'hint': hint,
    'source': source,
  };

  factory MathEvaluation.fromJson(Map<String, dynamic> json) {
    final status = switch (json['status']) {
      'correct' => MathEvaluationStatus.correct,
      'needs_review' => MathEvaluationStatus.needsReview,
      'uncertain' => MathEvaluationStatus.uncertain,
      'out_of_scope' => MathEvaluationStatus.outOfScope,
      _ => throw const FormatException('Invalid evaluation status'),
    };
    String? text(String key, int limit, {bool required = false}) {
      final value = json[key];
      if (value == null && !required) return null;
      if (value is! String || value.trim().isEmpty || value.length > limit) {
        throw const FormatException('Invalid evaluation text');
      }
      return value.trim();
    }

    final correct = json['isCorrect'];
    if ((status == MathEvaluationStatus.correct && correct != true) ||
        (status == MathEvaluationStatus.needsReview && correct != false) ||
        ((status == MathEvaluationStatus.uncertain ||
                status == MathEvaluationStatus.outOfScope) &&
            correct != null) ||
        !['local', 'ai'].contains(json['source'])) {
      throw const FormatException('Inconsistent evaluation');
    }
    return MathEvaluation(
      status: status,
      isCorrect: correct as bool?,
      source: json['source'] as String,
      feedback: text('feedback', 1200, required: true)!,
      expectedAnswer:
          status == MathEvaluationStatus.uncertain ||
              status == MathEvaluationStatus.outOfScope
          ? null
          : text('expectedAnswer', 300),
      hint: text('hint', 600),
    );
  }
}

class MathEvaluationException implements Exception {
  const MathEvaluationException(this.code);
  final String code;
  @override
  String toString() => 'MathEvaluationException($code)';
}
