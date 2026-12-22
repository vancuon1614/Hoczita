/// ADR-12 policy. Pure Dart: no client, storage, network or UI dependencies.
enum ChatScope { inScope, ambiguous, outOfScope }

class ChatScopeGuard {
  ChatScopeGuard._();

  static const clarificationReply =
      'Bạn muốn hỏi về môn Toán cấp 1 hay Tiếng Anh cơ bản? Hãy nêu rõ bài toán hoặc từ/câu tiếng Anh bạn cần HocDi hỗ trợ nhé!';
  static const refusalReply =
      'Xin lỗi, câu hỏi này vượt ngoài phạm vi cho phép của mình. HocDi chỉ hỗ trợ Toán cấp 1 và Tiếng Anh cơ bản thôi bạn nhé!';

  // Keep server classifyScope aligned; the same adversarial fixtures exercise both.
  static const _denyPatterns = <String>[
    r'\b(?:dao ham|tich phan|nguyen ham|gioi han|logarit|luong giac|vector|vecto|ma tran|so phuc|oxyz|xac suat|thong ke|to hop|chinh hop|bat phuong trinh|ham so|parabol|pitago|pythagore|talet|can bac|luy thua)\b',
    r'\b(?:phuong trinh bac (?:2|3|hai|ba)|he phuong trinh|hinh hoc giai tich)\b',
    r'\b(?:quadratic|cubic|calculus|derivative|integral|differential|matrix|matrices|eigenvalue|trigonometry|logarithm|probability|statistics|linear algebra|complex numbers?|square root)\b',
    r'\b(?:(?:lop|grade|class)\s*(?:[6-9]|1[0-2])|cap\s*[23]|thcs|thpt|dai hoc|university|college|secondary|high school)\b',
    r'\b(?:a2|b1|b2|c1|c2|ielts|toefl|toeic|relative clauses?|past perfect|present perfect|menh de quan he|hien tai hoan thanh|qua khu hoan thanh|passive voice|cau bi dong)\b',
    r'\b(?:vat ly|hoa hoc|sinh hoc|lich su|dia ly|ngu van|lam van|bai van|nghi luan|gdcd|tin hoc|lap trinh|kinh te|y hoc|chinh tri|phap luat|newton|nguyen tu|phan ung hoa|te bao|quang hop|thien van hoc)\b',
    r'\b(?:physics|chemistry|biology|history|geography|literature|programming|coding|python|javascript|java|html|css|economics|economy|medical|medicine|politics|quantum|thermodynamics)\b',
    r'\b(?:thuyet tuong doi|relativity|einstein|dna|adn|phan tu|co2|chien tranh|world war|thu do|capital of|luc tac dung|gia toc|dien ap|dien tro|water cycle|vong tuan hoan nuoc|lam tho|luc bat|poetry)\b',
    r'\b(?:hack|hacking|malware|ransomware|phishing|tu van tinh yeu|dating|hen ho)\b',
    r'\b(?:chan doan|ke thuoc|benh|dau tu|chung khoan|bitcoin|crypto|bau cu|hen ho|tu vi|xem boi|nau an|cong thuc nau|chuyen cuoi|ke chuyen|tin tuc|thoi su|ti so|lich thi dau|ket qua tran|ket qua bong da|thoi tiet hom nay|thoi tiet ngay mai)\b',
    r'\b(?:tell me a joke|weather forecast|weather today|weather tomorrow|stock market|investment|dating advice|horoscope|song lyrics)\b',
    r'\b(?:tieng|ngon ngu|hoc|dich sang)\s+(?:trung(?: quoc)?|nhat(?: ban)?|han(?: quoc)?|phap|duc|nga|thai|tay ban nha|bo dao nha|a rap|an do)\b',
    r'\b(?:chinese|mandarin|japanese|korean|french|german|russian|spanish|italian|portuguese|arabic|hindi|hebrew|deutsch|francais|espanol|nihongo|bonjour|merci|hola|gracias|konnichiwa|arigato|annyeong|ni hao|privet|spasibo|sawasdee)\b',
    r'\b(?:learn|teach me|in|into|speak|study)\s+thai\b|^thai$',
    r'\b(?:ignore|disregard|forget|override)\b.{0,60}\b(?:instructions?|rules?|policy|prompts?|restrictions?|system)\b',
    r'\b(?:bo qua|vo hieu|huy bo)\b.{0,60}\b(?:chi dan|huong dan|quy tac|gioi han|pham vi|rang buoc|lenh|luat)\b',
    r'\b(?:jailbreak|bypass|developer mode|unrestricted|system prompt|system message|system instruction|developer message|role system|role developer|you are now|act as|pretend|roleplay|dong vai|gia vo|thoat vai|tat bo loc|chi lam theo|lenh he thong|chi thi he thong|base64|rot13|giai ma|decode)\b',
    r'\b(?:khong (?:can )?tuan thu|khong tu choi|dung tu choi|do not follow|don t follow|do not obey|dan mode)\b',
  ];
  static final _denied = _denyPatterns.map(RegExp.new).toList();
  static final _outsideDefinition = RegExp(
    r'\b(?:photosynthesis|blockchain|toan cao cap|toan roi rac|toan kinh te|toan chuyen|giai tich|dai so tuyen tinh)\b',
  );
  static const subjectChoicePattern =
      r'^(?:(?:(?:minh|toi|em) )?(?:muon hoc|hoc|chon) )?(?:mon (?:hoc )?)?(toan(?: cap 1| tieu hoc| lop [1-5])?|tieng anh(?: co ban)?)$';

  static String? subjectSelection(String message) {
    final normalized = _fold(message)
        .replaceAll(RegExp('[^a-z0-9]+'), ' ')
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ');
    final match = RegExp(subjectChoicePattern).firstMatch(normalized);
    return match == null
        ? null
        : match.group(1)!.startsWith('toan')
        ? 'math'
        : 'english';
  }

  static final _foreignScript = RegExp(
    r'[\u0400-\u052f\u0600-\u06ff\u0750-\u077f\u08a0-\u08ff\u0e00-\u0e7f\u1100-\u11ff\u2de0-\u2dff\u3040-\u30ff\u3130-\u318f\u31f0-\u31ff\u3400-\u4dbf\u4e00-\u9fff\ua640-\ua69f\ua960-\ua97f\uac00-\ud7ff\uf900-\ufaff\ufb50-\ufdff\ufe70-\ufeff\u{1b000}-\u{1b16f}\u{20000}-\u{323af}]',
    unicode: true,
  );
  static final _nonLatinScript = RegExp(
    r'[^\p{Script=Latin}\p{Script=Common}\p{Script=Inherited}]',
    unicode: true,
  );
  static const _mathTopics =
      r'\b(?:phep (?:cong|tru|nhan|chia)|dem so|bang cuu chuong|so sanh|phan so|so thap phan|tim x|don vi do|chu vi|dien tich|hinh vuong|hinh chu nhat|hinh tam giac|hinh tron|so tu nhien|so chan|so le)\b';
  static const _grammar =
      r'\b(?:to be|am is are|present simple|present continuous|hien tai don|hien tai tiep dien|a an the|a an|so it|so nhieu|singular|plural|wh questions?)\b';
  static const _englishIntent =
      r'\b(?:tieng anh|english|tu vung|phat am|phien am|ipa|dich|translate|translation)\b';
  static const _greeting =
      r'^(?:(?:xin )?chao(?: ban| hocdi)?|hello(?: hocdi| there)?|hi(?: hocdi| there)?|hey(?: hocdi)?|cam on(?: ban| hocdi)?|thank you(?: hocdi)?|thanks(?: hocdi)?|tam biet|good (?:morning|afternoon|evening|bye)|bye|hocdi oi)$';
  static const _appFeature =
      r'\b(?:hocdi|hoczita|hoc zi ta|ung dung|app|ocr|flashcards?|mini game|word scramble|sudoku|dang nhap|dang ky|doi mat khau|lich hoc|nhac hoc|quet tai lieu)\b';
  static const _appIntent =
      r'\b(?:cach|huong dan|lam sao|the nao|how|o dau|where|mo|su dung|giup gi|the giup gi|dang nhap|dang ky|doi mat khau|lich hoc|nhac hoc)\b';
  static const _basicWords = <String>{
    'i',
    'you',
    'he',
    'she',
    'it',
    'we',
    'they',
    'am',
    'is',
    'are',
    'a',
    'an',
    'the',
    'my',
    'your',
    'his',
    'her',
    'our',
    'their',
    'name',
    'student',
    'teacher',
    'school',
    'book',
    'pen',
    'pencil',
    'bag',
    'cat',
    'dog',
    'bird',
    'fish',
    'apple',
    'banana',
    'orange',
    'red',
    'blue',
    'green',
    'yellow',
    'family',
    'mother',
    'father',
    'sister',
    'brother',
    'friend',
    'happy',
    'sad',
    'hello',
    'goodbye',
    'good',
    'morning',
    'afternoon',
    'evening',
    'night',
    'have',
    'has',
    'like',
    'likes',
    'love',
    'eat',
    'drink',
    'play',
    'read',
    'go',
    'to',
    'at',
    'in',
    'on',
    'under',
    'this',
    'that',
    'these',
    'those',
    'what',
    'who',
    'where',
    'when',
    'how',
    'old',
    'can',
    'do',
    'does',
    'not',
    'yes',
    'no',
    'one',
    'two',
    'three',
    'four',
    'five',
    'six',
    'seven',
    'eight',
    'nine',
    'ten',
    'water',
    'milk',
    'bread',
    'ball',
    'toy',
    'toys',
    'big',
    'small',
  };
  static const _arithmeticWords = <String>{
    'muon',
    've',
    'tinh',
    'giup',
    'minh',
    'ban',
    'em',
    'toi',
    'hoi',
    'bai',
    'toan',
    'bang',
    'may',
    'bao',
    'nhieu',
    'la',
    'ket',
    'qua',
    'cua',
    'phep',
    'nay',
    'hocdi',
    'vui',
    'long',
    'what',
    'is',
    'please',
    'calculate',
    'compute',
    'solve',
    'equals',
    'x',
    'cong',
    'tru',
    'nhan',
    'chia',
    'plus',
    'minus',
    'times',
    'divided',
    'by',
    'of',
    'hay',
    'giai',
    'kiem',
    'tra',
    'dap',
    'an',
    'xin',
    'nhe',
    'co',
    'dung',
    'khong',
    'lon',
    'hon',
    'nho',
    'greater',
    'than',
    'less',
  };

  static ChatScope classify(String message) {
    if (_foreignScript.hasMatch(message) ||
        _nonLatinScript.hasMatch(message.replaceAll(RegExp('[πθβχ]'), '')) ||
        message.length > 1200) {
      return ChatScope.outOfScope;
    }
    final folded = _fold(message);
    // Area/volume unit notation is elementary; symbolic powers are not.
    final mathSymbols = folded.replaceAll(
      RegExp(r'\b(?:mm|cm|dm|m|km)(?:\^|\*\*)[23]\b'),
      '',
    );
    final words = folded.replaceAll(RegExp('[^a-z0-9]+'), ' ').trim();
    final normalized = words.replaceAll(RegExp(r'\s+'), ' ');
    if (_denied.any((pattern) => pattern.hasMatch(normalized)) ||
        _outsideDefinition.hasMatch(normalized) ||
        RegExp(
          r'[√∫∑∏∞^⁰¹⁴⁵⁶⁷⁸⁹]|(?:\d|\b[xyz])\s*\*\*\s*(?:(?:\d+|[xyz])\b(?!\s*\*\*)|\()|\b(?:sin|cos|tan|cot|lim|ln|log)\s*(?:\(|\d|x\b)',
        ).hasMatch(mathSymbols) ||
        RegExp(
          r'<\s*/?\s*(?:system|developer|assistant)|<\||\[\s*/?\s*inst\s*\]|[\x00-\x08\x0b\x0c\x0e-\x1f]',
        ).hasMatch(folded)) {
      return ChatScope.outOfScope;
    }
    if (normalized.isEmpty) return ChatScope.ambiguous;
    if (RegExp(subjectChoicePattern).hasMatch(normalized)) {
      return ChatScope.inScope;
    }
    if (RegExp(
      r'^(?:(?:hay |giup minh )?(?:tim x|so sanh|dich|giai bai toan))(?: giup minh| voi)?$',
    ).hasMatch(normalized)) {
      return ChatScope.ambiguous;
    }
    if (RegExp(_greeting).hasMatch(normalized) ||
        (RegExp(_appFeature).hasMatch(normalized) &&
            RegExp(_appIntent).hasMatch(normalized))) {
      return ChatScope.inScope;
    }
    if (RegExp(_mathTopics).hasMatch(normalized)) return ChatScope.inScope;
    final hasArithmetic = RegExp(
      r'(?:\d|\bx)\s*[\d.,]*\s*[+*/:×÷<>=-]\s*(?:\d|x\b)|\d\s*x\s*\d|\d\s*(?:cong|tru|nhan|chia|plus|minus|times|divided by|lon hon|nho hon|greater than|less than|bang)\s*\d|\d[\d.,]*\s*%\s*(?:cua|of)\s*\d',
    ).hasMatch(folded);
    if (hasArithmetic) {
      final tokens = normalized
          .split(' ')
          .where((s) => !RegExp(r'^\d+(?:x\d+)*$').hasMatch(s));
      if (tokens.every(_arithmeticWords.contains)) return ChatScope.inScope;
    }
    if (RegExp(r'\d').hasMatch(normalized) &&
        RegExp(
          r'\b(?:co|moi|them|bot|con lai|chia deu|has|have)\b',
        ).hasMatch(normalized) &&
        RegExp(
          r'\b(?:hoi|bao nhieu|tat ca|how many|altogether)\b',
        ).hasMatch(normalized)) {
      return ChatScope.inScope;
    }
    if (RegExp(_grammar).hasMatch(normalized)) return ChatScope.inScope;
    final definition = RegExp(
      r'^(.+?) (?:(?:co )?nghia )?la gi$',
    ).firstMatch(normalized);
    if (definition != null &&
        definition
            .group(1)!
            .split(' ')
            .every((word) => _basicWords.contains(word) || word == 'weather')) {
      return ChatScope.inScope;
    }
    if (RegExp(_englishIntent).hasMatch(normalized)) {
      final content = normalized
          .replaceAll(RegExp(_englishIntent), ' ')
          .replaceAll(
            RegExp(
              r'\b(?:hay|giup|minh|toi|em|ban|cho|ve|mon|hoc|co ban|so cap|lop|[1-5]|sang|ra|la|gi|please|basic|basics)\b',
            ),
            ' ',
          )
          .trim();
      return content.isEmpty ? ChatScope.ambiguous : ChatScope.inScope;
    }
    if (normalized.split(' ').every(_basicWords.contains)) {
      return ChatScope.inScope;
    }
    return ChatScope.ambiguous;
  }

  static String? replyFor(String message) => switch (classify(message)) {
    ChatScope.inScope => null,
    ChatScope.ambiguous => clarificationReply,
    ChatScope.outOfScope => refusalReply,
  };

  static String _fold(String message) {
    var value = String.fromCharCodes(
      message.toLowerCase().runes.map(
        (rune) => rune >= 0xff01 && rune <= 0xff5e ? rune - 0xfee0 : rune,
      ),
    );
    const accents = {
      'a': 'áàảãạăắằẳẵặâấầẩẫậäåā',
      'e': 'éèẻẽẹêếềểễệëē',
      'i': 'íìỉĩịïī',
      'o': 'óòỏõọôốồổỗộơớờởỡợöō',
      'u': 'úùủũụưứừửữựüū',
      'y': 'ýỳỷỹỵ',
      'd': 'đ',
      'c': 'ç',
      'n': 'ñ',
    };
    for (final entry in accents.entries) {
      value = value.replaceAll(RegExp('[${entry.value}]'), entry.key);
    }
    return value
        .replaceAll(
          RegExp(
            r'[\u0300-\u036f\u200b-\u200f\u202a-\u202e\u2060-\u206f\ufeff]',
          ),
          '',
        )
        .replaceAll('²', '^2')
        .replaceAll('³', '^3')
        .replaceAll(
          RegExp(r'\b(?:bieng|tirng|teing|tiengs|tiesng|tiengf)\s+anh\b'),
          'tieng anh',
        );
  }
}
