import 'package:flutter/material.dart';

import 'data_service.dart';
import 'models.dart';
import 'quiz_screen.dart';
import 'widgets.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.day,
    required this.progress,
    required this.answers,
    required this.indices,
    this.elapsedSeconds,
  });

  final DayData day;
  final ProgressStore progress;
  final Map<int, int> answers;
  final List<int> indices;
  final int? elapsedSeconds;

  int get _score => indices
      .where((int i) => answers[i] == day.questions[i].answer)
      .length;

  List<int> get _wrong => indices
      .where((int i) => answers[i] != day.questions[i].answer)
      .toList();

  Map<String, List<int>> get _bySubject {
    final Map<String, List<int>> map = <String, List<int>>{};
    for (final int i in indices) {
      final String subject = day.questions[i].subject;
      final List<int> entry = map.putIfAbsent(subject, () => <int>[0, 0]);
      entry[1]++;
      if (answers[i] == day.questions[i].answer) {
        entry[0]++;
      }
    }
    return map;
  }

  String get _message {
    final double ratio = indices.isEmpty ? 0 : _score / indices.length;
    if (ratio >= 0.9) {
      return 'অসাধারণ! প্রায় সব ঠিক।';
    }
    if (ratio >= 0.7) {
      return 'খুব ভালো হয়েছে!';
    }
    if (ratio >= 0.5) {
      return 'ভালো, আরেকটু অনুশীলন করলেই হবে।';
    }
    return 'হাল ছেড়ো না — ভুলগুলো দেখে আবার চেষ্টা করো।';
  }

  @override
  Widget build(BuildContext context) {
    final double ratio =
        indices.isEmpty ? 0 : _score / indices.length;
    return Scaffold(
      body: RainbowBackground(
        kind: BgKind.result,
        texture: '✓',
        textureAlignment: Alignment.bottomRight,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'ফলাফল · দিন ${bn(day.day)}',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: ink,
                    shadows: floatShadow,
                  ),
                ),
                const SizedBox(height: 22),
                Center(
                  child: SizedBox(
                    width: 170,
                    height: 170,
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        SizedBox(
                          width: 170,
                          height: 170,
                          child: CircularProgressIndicator(
                            value: ratio,
                            strokeWidth: 14,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.35),
                            valueColor:
                                const AlwaysStoppedAnimation<Color>(ink),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              '${bn(_score)}/${bn(indices.length)}',
                              style: const TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.w900,
                                color: ink,
                                shadows: floatShadow,
                              ),
                            ),
                            Text(
                              '${bn((ratio * 100).round())}%',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                shadows: floatShadow,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    _message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: ink,
                      shadows: floatShadow,
                    ),
                  ),
                ),
                if (elapsedSeconds != null) ...<Widget>[
                  const SizedBox(height: 6),
                  Center(
                    child: Text(
                      'সময় লেগেছে ${bn(elapsedSeconds! ~/ 60)} মিনিট '
                      '${bn(elapsedSeconds! % 60)} সেকেন্ড',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        shadows: floatShadow,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                for (final MapEntry<String, List<int>> entry
                    in _bySubject.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: <Widget>[
                        Text(
                          entry.key,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFFFE600),
                            shadows: floatShadow,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${bn(entry.value[0])}/${bn(entry.value[1])}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: ink,
                            shadows: floatShadow,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 14),
                Expanded(
                  child: _wrong.isEmpty
                      ? const Center(
                          child: Text(
                            'কোনো ভুল নেই — সব ঠিক! 🎉',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: ink,
                              shadows: floatShadow,
                            ),
                          ),
                        )
                      : ListView(
                          children: <Widget>[
                            const Text(
                              'ভুলগুলো আবার দেখো',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                color: ink,
                                shadows: floatShadow,
                              ),
                            ),
                            const SizedBox(height: 10),
                            for (final int i in _wrong)
                              _WrongItem(
                                question: day.questions[i],
                                chosen: answers[i],
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: 14),
                if (_wrong.isNotEmpty) ...<Widget>[
                  PillButton(
                    label: 'ভুলগুলো আবার দাও',
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (BuildContext context) => QuizScreen(
                            day: day,
                            progress: progress,
                            onlyIndices: _wrong,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                ],
                PillButton(
                  label: 'দিন ${bn(day.day)} আবার দাও',
                  onPressed: () async {
                    await progress.resetDay(day.day);
                    if (!context.mounted) {
                      return;
                    }
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (BuildContext context) =>
                            QuizScreen(day: day, progress: progress),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                PillButton(
                  label: 'হোমে ফিরো',
                  onPressed: () =>
                      Navigator.of(context).popUntil(
                    (Route<dynamic> route) => route.isFirst,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WrongItem extends StatelessWidget {
  const _WrongItem({required this.question, required this.chosen});

  final Question question;
  final int? chosen;

  static const List<String> _keys = <String>['ক', 'খ', 'গ', 'ঘ'];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.55),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            question.text,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: ink,
              shadows: floatShadow,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            chosen == null
                ? 'উত্তর দাওনি'
                : 'তোমার উত্তর: ${_keys[chosen!]}. '
                    '${question.options[chosen!]}',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFFB00020),
              shadows: floatShadow,
            ),
          ),
          Text(
            'সঠিক উত্তর: ${_keys[question.answer]}. '
            '${question.options[question.answer]}',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0B6E2F),
              shadows: floatShadow,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            question.explanation,
            style: const TextStyle(
              fontSize: 15,
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: ink,
              shadows: floatShadow,
            ),
          ),
        ],
      ),
    );
  }
}
