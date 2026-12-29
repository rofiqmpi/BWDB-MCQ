import 'package:flutter/material.dart';

import 'data_service.dart';
import 'models.dart';
import 'quiz_screen.dart';
import 'widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.days,
    required this.progress,
  });

  final ValueNotifier<List<DayData>> days;
  final ProgressStore progress;

  /// Same dynamic label as the website: শুরু করো / চালিয়ে যাও / শেষ.
  String _continueLabel(DayData day) {
    final int answered = progress.answers(day.day).length;
    if (answered >= day.questions.length) {
      return 'দিন ${bn(day.day)} শেষ — আবার দাও →';
    }
    if (answered > 0) {
      return 'দিন ${bn(day.day)} চালিয়ে যাও →';
    }
    return 'দিন ${bn(day.day)} শুরু করো →';
  }

  void _openDay(BuildContext context, DayData day) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) =>
            QuizScreen(day: day, progress: progress),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RainbowBackground(
        kind: BgKind.home,
        child: SafeArea(
          child: ValueListenableBuilder<List<DayData>>(
            valueListenable: days,
            builder: (BuildContext context, List<DayData> list, _) {
              final DayData latest = list.last;
              return LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
                    child: ConstrainedBox(
                      constraints:
                          BoxConstraints(minHeight: box.maxHeight - 40),
                      child: IntrinsicHeight(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Image.asset(
                                    'assets/logo.png',
                                    width: 52,
                                    height: 52,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      'BWDB MCQ',
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w900,
                                        color: ink,
                                        shadows: floatShadow,
                                      ),
                                    ),
                                    Text(
                                      'অফিস সহায়ক পরীক্ষা',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                        shadows: floatShadow,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 34),
                            const Text(
                              'প্রতিদিন ২০টা\nপ্রশ্ন। ব্যস।',
                              style: TextStyle(
                                fontSize: 44,
                                height: 1.15,
                                fontWeight: FontWeight.w900,
                                color: ink,
                                shadows: floatShadow,
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'বাংলা, ইংরেজি, গণিত, সাধারণ জ্ঞান — ৫টা করে। '
                              'উত্তরে চাপ দিলেই ঠিক/ভুল আর ব্যাখ্যা। '
                              'প্রতিদিন সকালে নতুন দিনের প্রশ্ন।',
                              style: TextStyle(
                                fontSize: 16,
                                height: 1.45,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                shadows: floatShadow,
                              ),
                            ),
                            // Flexible space keeps the buttons low on tall
                            // phones without overflowing small ones.
                            const Spacer(),
                            const SizedBox(height: 36),
                            PillButton(
                              label: _continueLabel(latest),
                              fontSize: 21,
                              onPressed: () => _openDay(context, latest),
                            ),
                            const SizedBox(height: 18),
                            PillButton(
                              label: 'সব দিন দেখো',
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (BuildContext context) =>
                                        DaysScreen(
                                      days: days,
                                      progress: progress,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 6),
                            const _Slogan(),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Slogan extends StatelessWidget {
  const _Slogan();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: <Widget>[
        Text(
          'প্রতিদিন অনুশীলন করো',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: ink,
            shadows: floatShadow,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'অল্প অল্প করে এগিয়ে যাও',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            shadows: floatShadow,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'সাফল্য আসবেই একদিন',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFFFFE600),
            shadows: floatShadow,
          ),
        ),
      ],
    );
  }
}

/// Every day ever published, newest first — one 3D pill per day.
class DaysScreen extends StatelessWidget {
  const DaysScreen({
    super.key,
    required this.days,
    required this.progress,
  });

  final ValueNotifier<List<DayData>> days;
  final ProgressStore progress;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RainbowBackground(
        kind: BgKind.home,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    RoundBackButton(
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 14),
                    const Text(
                      'সব দিন',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: ink,
                        shadows: floatShadow,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                Expanded(
                  child: ValueListenableBuilder<List<DayData>>(
                    valueListenable: days,
                    builder: (BuildContext context, List<DayData> list, _) {
                      final List<DayData> reversed =
                          list.reversed.toList();
                      return ListView.separated(
                        itemCount: reversed.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 16),
                        itemBuilder: (BuildContext context, int i) {
                          final DayData day = reversed[i];
                          final int? best = progress.best(day.day);
                          final String label = 'দিন ${bn(day.day)} · '
                              '${day.date} · '
                              '${bn(day.questions.length)} প্রশ্ন'
                              '${best == null ? '' : ' · সেরা ${bn(best)}'}';
                          return PillButton(
                            label: label,
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (BuildContext context) =>
                                      QuizScreen(
                                    day: day,
                                    progress: progress,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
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
