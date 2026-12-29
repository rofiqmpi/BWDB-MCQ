import 'package:flutter/material.dart';

import 'data_service.dart';
import 'lesson_screen.dart';
import 'models.dart';
import 'quiz_screen.dart';
import 'widgets.dart';

/// Subject order everywhere topics are grouped.
const List<String> _subjectOrder = <String>[
  'বাংলা',
  'English',
  'গণিত',
  'সাধারণ জ্ঞান',
];

/// Unique topics of a day (first question carrying each topic wins),
/// grouped by subject in [_subjectOrder]; unknown subjects go last.
Map<String, List<Question>> topicsBySubject(DayData day) {
  final Map<String, List<Question>> grouped = <String, List<Question>>{};
  final Set<String> seen = <String>{};
  for (final Question q in day.questions) {
    final String? topic = q.topic;
    if (topic == null || topic.isEmpty || !seen.add(topic)) {
      continue;
    }
    grouped.putIfAbsent(q.subject, () => <Question>[]).add(q);
  }
  final Map<String, List<Question>> ordered = <String, List<Question>>{};
  for (final String subject in _subjectOrder) {
    if (grouped.containsKey(subject)) {
      ordered[subject] = grouped[subject]!;
    }
  }
  for (final MapEntry<String, List<Question>> entry in grouped.entries) {
    ordered.putIfAbsent(entry.key, () => entry.value);
  }
  return ordered;
}

int topicCount(DayData day) => topicsBySubject(day)
    .values
    .fold(0, (int sum, List<Question> list) => sum + list.length);

/// Day hub — the flow the user asked for: first read the day's topics,
/// then practise, then sit the exam. Tapping a day anywhere opens this.
class DayHubScreen extends StatelessWidget {
  const DayHubScreen({
    super.key,
    required this.day,
    required this.progress,
  });

  final DayData day;
  final ProgressStore progress;

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => screen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int topics = topicCount(day);
    return Scaffold(
      body: RainbowBackground(
        kind: BgKind.home,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints box) {
              // No scrolling: scale down on short phones (~360x640).
              final double s =
                  (box.maxHeight / 800).clamp(0.72, 1.0).toDouble();
              return Padding(
                padding: EdgeInsets.fromLTRB(22, 18 * s, 22, 22 * s),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        RoundBackButton(
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            'দিন ${bn(day.day)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 30 * s,
                              fontWeight: FontWeight.w900,
                              color: ink,
                              shadows: floatShadow,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10 * s),
                    Text(
                      '${day.date} · ${bn(day.questions.length)} প্রশ্ন'
                      '${topics > 0 ? ' · ${bn(topics)} টপিক' : ''}',
                      style: TextStyle(
                        fontSize: 17 * s,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFFFE600),
                        shadows: floatShadow,
                      ),
                    ),
                    SizedBox(height: 14 * s),
                    Text(
                      'আগে টপিকগুলো পড়ো — যতভাবেই ঘুরিয়ে প্রশ্ন '
                      'করুক, পারবে। তারপর অনুশীলন, শেষে পরীক্ষা।',
                      style: TextStyle(
                        fontSize: 16 * s,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        shadows: floatShadow,
                      ),
                    ),
                    const Spacer(),
                    _Step(
                      scale: s,
                      label: '১. টপিকগুলো পড়ো',
                      caption: 'প্রতিটা টপিক সহজ করে বোঝানো',
                      onPressed: () => _push(
                        context,
                        TopicsScreen(day: day, progress: progress),
                      ),
                    ),
                    SizedBox(height: 16 * s),
                    _Step(
                      scale: s,
                      label: '২. অনুশীলন করো',
                      caption: 'উত্তর দিলেই ঠিক/ভুল আর ব্যাখ্যা',
                      onPressed: () => _push(
                        context,
                        QuizScreen(day: day, progress: progress),
                      ),
                    ),
                    SizedBox(height: 16 * s),
                    _Step(
                      scale: s,
                      label: '৩. পরীক্ষা দাও',
                      caption: 'সময় বাঁধা, ভুলে -০.২৫',
                      onPressed: () => _push(
                        context,
                        QuizScreen(
                          day: day,
                          progress: progress,
                          initialMode: QuizMode.exam,
                        ),
                      ),
                    ),
                    const Spacer(),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.scale,
    required this.label,
    required this.caption,
    required this.onPressed,
  });

  final double scale;
  final String label;
  final String caption;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        PillButton(
          label: label,
          fontSize: 21 * scale,
          verticalPadding: 19 * scale,
          onPressed: onPressed,
        ),
        SizedBox(height: 5 * scale),
        Text(
          caption,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13 * scale,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            shadows: floatShadow,
          ),
        ),
      ],
    );
  }
}

/// All topics of one day, grouped by subject. Subject chips switch the
/// group; topics are paginated six per page — no scrolling anywhere.
/// Tapping a topic opens its lesson.
class TopicsScreen extends StatefulWidget {
  const TopicsScreen({super.key, required this.day, required this.progress});

  final DayData day;
  final ProgressStore progress;

  @override
  State<TopicsScreen> createState() => _TopicsScreenState();
}

class _TopicsScreenState extends State<TopicsScreen> {
  static const int _perPage = 6;
  String? _subject;
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final Map<String, List<Question>> grouped =
        topicsBySubject(widget.day);
    final List<String> subjects = grouped.keys.toList();
    final String subject =
        (_subject != null && grouped.containsKey(_subject))
            ? _subject!
            : (subjects.isEmpty ? '' : subjects.first);
    final List<Question> topics = grouped[subject] ?? <Question>[];
    final int pages =
        topics.isEmpty ? 1 : (topics.length + _perPage - 1) ~/ _perPage;
    final int page = _page.clamp(0, pages - 1).toInt();
    final List<Question> slice =
        topics.skip(page * _perPage).take(_perPage).toList();

    return Scaffold(
      body: RainbowBackground(
        kind: subject.isEmpty ? BgKind.home : bgForSubject(subject),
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
                    Expanded(
                      child: Text(
                        'টপিকগুলো পড়ো',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: ink,
                          shadows: floatShadow,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'দিন ${bn(widget.day.day)} · '
                  '${bn(topicCount(widget.day))} টপিক',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFFFE600),
                    shadows: floatShadow,
                  ),
                ),
                const SizedBox(height: 16),
                if (subjects.isEmpty)
                  const Expanded(
                    child: Center(
                      child: Text(
                        'এই দিনের টপিক এখনো যোগ হয়নি।',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          shadows: floatShadow,
                        ),
                      ),
                    ),
                  )
                else ...<Widget>[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final String name in subjects)
                        _SubjectChip(
                          label: '$name (${bn(grouped[name]!.length)})',
                          selected: name == subject,
                          onTap: () => setState(() {
                            _subject = name;
                            _page = 0;
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Expanded(
                    child: Column(
                      children: <Widget>[
                        for (int i = 0; i < slice.length; i++) ...<Widget>[
                          if (i > 0) const SizedBox(height: 12),
                          PillButton(
                            label: slice[i].topic ?? slice[i].subject,
                            fontSize: 18,
                            verticalPadding: 14,
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (BuildContext context) =>
                                      LessonScreen(
                                        question: slice[i],
                                        day: widget.day,
                                        progress: widget.progress,
                                      ),
                                ),
                              );
                            },
                          ),
                        ],
                        const Spacer(),
                        if (pages > 1)
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              _TopicPageButton(
                                label: '← আগের',
                                enabled: page > 0,
                                onTap: () =>
                                    setState(() => _page = page - 1),
                              ),
                              Text(
                                '${bn(page + 1)}/${bn(pages)}',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  shadows: floatShadow,
                                ),
                              ),
                              _TopicPageButton(
                                label: 'পরের →',
                                enabled: page < pages - 1,
                                onTap: () =>
                                    setState(() => _page = page + 1),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SubjectChip extends StatelessWidget {
  const _SubjectChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: selected
              ? Colors.white.withValues(alpha: 0.9)
              : Colors.white.withValues(alpha: 0.25),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.95),
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: ink.withValues(alpha: 0.25),
              offset: const Offset(0, 4),
              blurRadius: 10,
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: selected ? ink : Colors.white,
            shadows: selected ? null : floatShadow,
          ),
        ),
      ),
    );
  }
}

class _TopicPageButton extends StatelessWidget {
  const _TopicPageButton({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w900,
            color: enabled
                ? const Color(0xFFFFE600)
                : Colors.white.withValues(alpha: 0.4),
            shadows: floatShadow,
          ),
        ),
      ),
    );
  }
}
