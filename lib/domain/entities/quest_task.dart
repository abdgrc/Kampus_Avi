/// Desteklenen görev cevap türleri (Ödev Gereksinimi 2.2)
enum AnswerType {
  multipleChoice,
  numeric,
  shortText,
}

/// Görevin yaşam döngüsü durumları (Ödev Gereksinimi 2.4)
enum TaskStatus {
  locked,
  ready,
  inProgress,
  completed,
}

/// Saf Domain Varlığı: Bir istasyon görevini ve cevap doğrulama kurallarını temsil eder.
class QuestTask {
  final String id;
  final String stationCode;
  final String title;
  final String stationName;
  final String storyText;
  final String questionText;
  final AnswerType answerType;
  final List<String> options;
  final String correctAnswer;
  final List<String> hints;
  final String discoveredClue;
  final String nextGuidance;
  final List<String> prerequisites;

  QuestTask({
    required this.id,
    required this.stationCode,
    required this.title,
    required this.stationName,
    required this.storyText,
    required this.questionText,
    required this.answerType,
    this.options = const [],
    required this.correctAnswer,
    required this.hints,
    required this.discoveredClue,
    required this.nextGuidance,
    this.prerequisites = const [],
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError('Task id cannot be empty.');
    }
    if (stationCode.trim().isEmpty) {
      throw ArgumentError('Station code cannot be empty.');
    }
    if (hints.isEmpty || hints.length > 2) {
      throw ArgumentError('Each task must provide 1 or 2 hints.');
    }
    if (answerType == AnswerType.multipleChoice && options.length < 2) {
      throw ArgumentError('Multiple choice tasks must have at least 2 options.');
    }
  }

  /// Cevap doğrulama politikası (Ödev Gereksinimi 2.5):
  /// - Baş ve sondaki boşluklar her zaman yok sayılır.
  /// - Metin ve çoktan seçmeli cevaplar büyük/küçük harf duyarsız karşılaştırılır.
  /// - Sayısal cevaplar tam sayı/ondalık değer eşitliği ile kontrol edilir.
  bool validateAnswer(String rawInput) {
    final cleanedInput = rawInput.trim();
    final cleanedExpected = correctAnswer.trim();

    if (cleanedInput.isEmpty) return false;

    switch (answerType) {
      case AnswerType.numeric:
        final inputNum = num.tryParse(cleanedInput);
        final expectedNum = num.tryParse(cleanedExpected);
        if (inputNum == null || expectedNum == null) return false;
        return inputNum == expectedNum;

      case AnswerType.multipleChoice:
      case AnswerType.shortText:
        return cleanedInput.toLowerCase() == cleanedExpected.toLowerCase();
    }
  }
}
