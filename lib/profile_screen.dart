import 'package:flutter/material.dart';

import 'data_service.dart';
import 'day_screen.dart';
import 'models.dart';
import 'quiz_screen.dart';
import 'widgets.dart';

/// Subject order everywhere progress is grouped.
const List<String> _subjectOrder = <String>[
  'বাংলা',
  'English',
  'গণিত',
  'সাধারণ জ্ঞান',
];

/// Profile: everything about the user's own progress in one place —
/// total solved, right/wrong, accuracy, streak, review due,
/// bookmarks, per-subject and per-day progress, weak topics and exam
/// history — plus a continue entry that jumps straight back to where
/// they left off (user direction 2026-12-30). No cards: content
/// floats on the rainbow with hairlines, like the library screens.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.days,
    required this.progress,
  });

  final List<DayData> days;
  final ProgressStore progress;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  List<DayData> get _days => widget.days;
  ProgressStore get _progress => widget.progress;

  void _push(Widget screen) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(
          builder: (BuildContext context) => screen,
        ))
        .then((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _editName() async {
    final TextEditingController controller =
        TextEditingController(text: _progress.profileName);
    final String? name = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('তোমার নাম'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'নাম লিখো…'),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('বাতিল'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('সংরক্ষণ করো'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name != null) {
      await _progress.saveProfileName(name);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    // Totals across every day.
    int solved = 0;
    int correct = 0;
    int totalQuestions = 0;
    int bookmarks = 0;
    final Map<String, List<int>> subjectStats = <String, List<int>>{};
    for (final DayData day in _days) {
      final Map<int, int> answers = _progress.answers(day.day);
      totalQuestions += day.questions.length;
      bookmarks += _progress.flags(day.day).length;
      for (int i = 0; i < day.questions.length; i++) {
        final Question q = day.questions[i];
        final List<int> stat =
            subjectStats.putIfAbsent(q.subject, () => <int>[0, 0, 0]);
        stat[2]++; // total
        final int? chosen = answers[i];
        if (chosen != null) {
          solved++;
          stat[0]++; // solved
          if (chosen == q.answer) {
            correct++;
            stat[1]++; // correct
          }
        }
      }
    }
    final int wrong = solved - correct;
    final int accuracy = solved == 0 ? 0 : (correct * 100 / solved).round();
    final int due = _progress.dueReviews().length;
    final int streak = _progress.streakDays;
    final List<Map<String, dynamic>> exams = _progress.examHistory();
    final List<_WeakTopic> weak = _weakTopics(_days, _progress);
    // Wrong-question review list + syllabus completion.
    final List<(DayData, int)> wrongList = <(DayData, int)>[];
    final Set<String> allTopics = <String>{};
    final Set<String> doneTopics = <String>{};
    for (final DayData day in _days) {
      final Map<int, int> answers = _progress.answers(day.day);
      for (int i = 0; i < day.questions.length; i++) {
        final Question q = day.questions[i];
        if (q.topic != null && q.topic!.isNotEmpty) {
          allTopics.add('${day.day}|${q.topic}');
          if (answers.containsKey(i)) {
            doneTopics.add('${day.day}|${q.topic}');
          }
        }
        if (answers.containsKey(i) && answers[i] != q.answer) {
          wrongList.add((day, i));
        }
      }
    }
    final int syllabusPct = allTopics.isEmpty
        ? 0
        : (doneTopics.length * 100 / allTopics.length).round();
    final String name = _progress.profileName;

    // Continue entry: the last place they studied, if unfinished.
    DayData? continueDay;
    String? continueLabel;
    QuizMode continueMode = QuizMode.practice;
    final Map<String, dynamic>? last = _progress.lastActivity();
    if (last != null) {
      for (final DayData day in _days) {
        if (day.day == last['day']) continueDay = day;
      }
      if (continueDay != null) {
        final int answered = _progress.answers(continueDay.day).length;
        if (last['mode'] == 'exam' &&
            _progress.examState(continueDay.day) != null) {
          continueMode = QuizMode.exam;
          final int pos =
              (_progress.examState(continueDay.day)!['pos'] as int? ?? 0) + 1;
          continueLabel = 'পরীক্ষা চালিয়ে যাও · দিন ${bn(continueDay.day)}'
              ' · ${bn(pos)} নম্বর প্রশ্ন থেকে →';
        } else if (answered < continueDay.questions.length) {
          final int pos = (_progress.practicePos(continueDay.day) ?? 0) + 1;
          continueLabel = 'চালিয়ে যাও · দিন ${bn(continueDay.day)}'
              ' · ${bn(pos)} নম্বর থেকে →';
        }
      }
    }

    return Scaffold(
      body: RainbowBackground(
        kind: BgKind.home,
        texture: '✓',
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
                      'আমার প্রোফাইল',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: ink,
                        shadows: floatShadow,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView(
                    children: <Widget>[
                      // Profile information: round avatar, name
                      // (tap to edit), exam line.
                      Center(
                        child: Column(
                          children: <Widget>[
                            Container(
                              width: 92,
                              height: 92,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: rainbow,
                                ),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                                boxShadow: <BoxShadow>[
                                  BoxShadow(
                                    color: ink.withValues(alpha: 0.30),
                                    offset: const Offset(0, 8),
                                    blurRadius: 18,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.person,
                                size: 56,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 10),
                            GestureDetector(
                              onTap: _editName,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    name.isEmpty ? 'নাম বসাও' : name,
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w900,
                                      color: ink,
                                      shadows: floatShadow,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.edit,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'BWDB MCQ · অফিস সহায়ক পরীক্ষা',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                shadows: floatShadow,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (continueDay != null && continueLabel != null) ...<Widget>[
                        PillButton(
                          label: continueLabel,
                          fontSize: 17,
                          verticalPadding: 15,
                          onPressed: () => _push(
                            QuizScreen(
                              day: continueDay!,
                              progress: _progress,
                              initialMode: continueMode,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      _Section('আমার অগ্রগতি'),
                      _StatRow('মোট সমাধান', '${bn(solved)}/${bn(totalQuestions)}টা'),
                      _StatRow('ঠিক উত্তর', '${bn(correct)}টা',
                          color: const Color(0xFF1B7A43)),
                      _StatRow('ভুল উত্তর', '${bn(wrong)}টা',
                          color: const Color(0xFFC62828)),
                      _StatRow('সঠিকের হার', '${bn(accuracy)}%'),
                      _StatRow('টানা পড়ার দিন', '🔥 ${bn(streak)} দিন'),
                      _StatRow('আজকের রিভিউ বাকি', '${bn(due)}টা'),
                      _StatRow('বুকমার্ক করা প্রশ্ন', '⚑ ${bn(bookmarks)}টা'),
                      _StatRow('পরীক্ষা দিয়েছ', '${bn(exams.length)}বার'),
                      _StatRow(
                        'সিলেবাস শেষ',
                        '${bn(doneTopics.length)}/${bn(allTopics.length)}'
                            ' টপিক · ${bn(syllabusPct)}%',
                      ),
                      _Section('বিষয় অনুযায়ী'),
                      for (final String subject in _subjectOrder)
                        if (subjectStats.containsKey(subject))
                          _ProgressRow(
                            leading: subjectGlyph(subject),
                            leadingColor: subjectColor(subject),
                            title: subject,
                            done: subjectStats[subject]![0],
                            total: subjectStats[subject]![2],
                            detail: 'ঠিক ${bn(subjectStats[subject]![1])}টা',
                            barColor: subjectColor(subject),
                          ),
                      _Section('দিন অনুযায়ী'),
                      for (final DayData day in _days.reversed)
                        _ProgressRow(
                          title: 'দিন ${bn(day.day)} · ${day.date}',
                          done: _progress.answers(day.day).length,
                          total: day.questions.length,
                          detail: _progress.best(day.day) == null
                              ? null
                              : 'সেরা ${bn(_progress.best(day.day)!)}',
                          barColor: ink,
                          onTap: () => _push(
                            DayHubScreen(day: day, progress: _progress),
                          ),
                        ),
                      if (weak.isNotEmpty) ...<Widget>[
                        _Section('দুর্বল টপিক'),
                        for (final _WeakTopic topic in weak.take(5))
                          _StatRow(
                            '${topic.name} · দিন ${bn(topic.day.day)}',
                            'ভুল ${bn(topic.wrong)}/${bn(topic.answered)}',
                            color: const Color(0xFFC62828),
                            onTap: () => _push(
                              QuizScreen(
                                day: topic.day,
                                progress: _progress,
                                onlyIndices: topic.indices,
                              ),
                            ),
                          ),
                      ],
                      if (wrongList.isNotEmpty) ...<Widget>[
                        _Section('ভুল প্রশ্ন আবার দেখো (${bn(wrongList.length)}টা)'),
                        for (final (DayData day, int index)
                            in wrongList.take(8))
                          _StatRow(
                            day.questions[index].text,
                            'দিন ${bn(day.day)}',
                            color: const Color(0xFFC62828),
                            onTap: () => _push(
                              QuizScreen(
                                day: day,
                                progress: _progress,
                                onlyIndices: <int>[index],
                              ),
                            ),
                          ),
                      ],
                      if (exams.isNotEmpty) ...<Widget>[
                        _Section('পরীক্ষার ফলাফল'),
                        for (final Map<String, dynamic> exam in exams.take(10))
                          _StatRow(
                            'দিন ${bn(exam['day'] as int)} পরীক্ষা',
                            'ঠিক ${bn(exam['correct'] as int)}/'
                                '${bn(exam['total'] as int)}',
                          ),
                      ],
                      const SizedBox(height: 18),
                      const Text(
                        'তোমার অগ্রগতি এই ফোনে সংরক্ষিত থাকে, '
                        'আর background-এ তোমার নিজের ID-তেও জমা হয়।',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          shadows: floatShadow,
                        ),
                      ),
                    ],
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

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w900,
          color: Color(0xFFFFE600),
          shadows: floatShadow,
        ),
      ),
    );
  }
}

/// One floating stat line with a hairline under it — no card box.
class _StatRow extends StatelessWidget {
  const _StatRow(this.title, this.value, {this.color, this.onTap});

  final String title;
  final String value;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
          ),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: ink,
                  shadows: floatShadow,
                ),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: color ?? ink,
                shadows: floatShadow,
              ),
            ),
            if (onTap != null)
              const Icon(Icons.chevron_right, size: 22, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

/// Progress line: title, done/total, and a slim bar floating on the
/// gradient.
class _ProgressRow extends StatelessWidget {
  const _ProgressRow({
    required this.title,
    required this.done,
    required this.total,
    required this.barColor,
    this.leading,
    this.leadingColor,
    this.detail,
    this.onTap,
  });

  final String title;
  final int done;
  final int total;
  final Color barColor;
  final String? leading;
  final Color? leadingColor;
  final String? detail;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final double fraction = total == 0 ? 0 : done / total;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                if (leading != null) ...<Widget>[
                  Text(
                    leading!,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: leadingColor ?? ink,
                      shadows: floatShadow,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: ink,
                      shadows: floatShadow,
                    ),
                  ),
                ),
                Text(
                  '${bn(done)}/${bn(total)}'
                  '${detail == null ? '' : ' · $detail'}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: ink,
                    shadows: floatShadow,
                  ),
                ),
                if (onTap != null)
                  const Icon(Icons.chevron_right,
                      size: 22, color: Colors.white),
              ],
            ),
            const SizedBox(height: 7),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 8,
                backgroundColor: Colors.white.withValues(alpha: 0.45),
                valueColor: AlwaysStoppedAnimation<Color>(barColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeakTopic {
  const _WeakTopic({
    required this.day,
    required this.name,
    required this.indices,
    required this.wrong,
    required this.answered,
  });

  final DayData day;
  final String name;
  final List<int> indices;
  final int wrong;
  final int answered;
}

/// Topics with the most wrong answers first (same rule as the
/// library's weak-topics screen).
List<_WeakTopic> _weakTopics(List<DayData> days, ProgressStore progress) {
  final List<_WeakTopic> out = <_WeakTopic>[];
  for (final DayData day in days) {
    final Map<int, int> answers = progress.answers(day.day);
    if (answers.isEmpty) continue;
    final Map<String, List<int>> indicesByName = <String, List<int>>{};
    for (int i = 0; i < day.questions.length; i++) {
      final Question q = day.questions[i];
      indicesByName.putIfAbsent(q.topic ?? q.subject, () => <int>[]).add(i);
    }
    final Map<String, int> wrongByName = <String, int>{};
    final Map<String, int> answeredByName = <String, int>{};
    answers.forEach((int index, int chosen) {
      if (index < 0 || index >= day.questions.length) return;
      final Question q = day.questions[index];
      final String name = q.topic ?? q.subject;
      answeredByName[name] = (answeredByName[name] ?? 0) + 1;
      if (chosen != q.answer) {
        wrongByName[name] = (wrongByName[name] ?? 0) + 1;
      }
    });
    wrongByName.forEach((String name, int wrong) {
      out.add(_WeakTopic(
        day: day,
        name: name,
        indices: indicesByName[name] ?? <int>[],
        wrong: wrong,
        answered: answeredByName[name] ?? wrong,
      ));
    });
  }
  out.sort((_WeakTopic a, _WeakTopic b) =>
      b.wrong.compareTo(a.wrong));
  return out;
}
