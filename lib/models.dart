/// Data models for one practice day and its questions.
///
/// The JSON shape is identical in three places, so the daily update flow
/// stays simple:
///  * bundled `assets/days.json` (works offline from first install),
///  * `days.json` published on GitHub Pages (fetched when online),
///  * the local cache in shared_preferences (fetched days stay offline).
class Question {
  const Question({
    required this.subject,
    required this.text,
    required this.options,
    required this.answer,
    required this.explanation,
    this.topic,
    this.lesson,
    this.previousYear,
  });

  factory Question.fromJson(Map<String, dynamic> json) {
    final Object? py = json['py'];
    return Question(
      subject: json['s'] as String,
      text: json['q'] as String,
      options: (json['o'] as List<dynamic>).cast<String>(),
      answer: json['a'] as int,
      explanation: json['e'] as String,
      // Optional: older days without topic/lesson still load.
      topic: json['t'] as String?,
      lesson: json['l'] as String?,
      // Previous-year marker: `true` means generically from a previous
      // year, any other value (e.g. a year string) is kept as text.
      previousYear: py == true
          ? 'আগের বছর'
          : (py == null || py == false ? null : py.toString()),
    );
  }

  final String subject;
  final String text;
  final List<String> options;

  /// Index of the correct option.
  final int answer;
  final String explanation;

  /// Topic name (Bengali), e.g. সন্ধি. Null on older days.
  final String? topic;

  /// Detailed easy lesson for the topic, shown in Practice mode only.
  final String? lesson;

  /// Previous-year label (e.g. আগের বছর or a specific year), if this
  /// question came from a previous year's exam. Null otherwise.
  final String? previousYear;

  Map<String, dynamic> toJson() => <String, dynamic>{
        's': subject,
        'q': text,
        'o': options,
        'a': answer,
        'e': explanation,
        if (topic != null) 't': topic,
        if (lesson != null) 'l': lesson,
        if (previousYear != null) 'py': previousYear,
      };
}

class DayData {
  const DayData({
    required this.day,
    required this.date,
    required this.questions,
  });

  factory DayData.fromJson(Map<String, dynamic> json) {
    return DayData(
      day: json['day'] as int,
      date: json['date'] as String,
      questions: (json['questions'] as List<dynamic>)
          .map((dynamic q) => Question.fromJson(q as Map<String, dynamic>))
          .toList(),
    );
  }

  final int day;
  final String date;
  final List<Question> questions;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'day': day,
        'date': date,
        'questions': questions.map((Question q) => q.toJson()).toList(),
      };
}

/// Bengali digits for day numbers, scores and the timer.
String bn(Object value) {
  const String digits = '০১২৩৪৫৬৭৮৯';
  return value.toString().replaceAllMapped(
        RegExp(r'\d'),
        (Match m) => digits[int.parse(m.group(0)!)],
      );
}
