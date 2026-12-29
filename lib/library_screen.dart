import 'package:flutter/material.dart';

import 'data_service.dart';
import 'lesson_screen.dart';
import 'models.dart';
import 'quiz_screen.dart';
import 'widgets.dart';

/// Subject order everywhere topics are grouped; unknown subjects go last.
const List<String> _subjectOrder = <String>[
  'বাংলা',
  'English',
  'গণিত',
  'সাধারণ জ্ঞান',
];

void _push(BuildContext context, Widget screen) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (BuildContext context) => screen,
    ),
  );
}

/// One topic within one day: every question index carrying that topic.
class _TopicRef {
  const _TopicRef({
    required this.day,
    required this.topic,
    required this.subject,
    required this.indices,
  });

  final DayData day;
  final String topic;
  final String subject;
  final List<int> indices;

  Question get first => day.questions[indices.first];
}

/// Unique (day, topic) pairs across all days, in day order.
List<_TopicRef> _topicRefs(List<DayData> days) {
  final Map<String, _TopicRef> byKey = <String, _TopicRef>{};
  for (final DayData day in days) {
    for (int i = 0; i < day.questions.length; i++) {
      final Question q = day.questions[i];
      final String? topic = q.topic;
      if (topic == null || topic.isEmpty) {
        continue;
      }
      final String key = '${day.day}|$topic';
      final _TopicRef? existing = byKey[key];
      if (existing == null) {
        byKey[key] = _TopicRef(
          day: day,
          topic: topic,
          subject: q.subject,
          indices: <int>[i],
        );
      } else {
        existing.indices.add(i);
      }
    }
  }
  return byKey.values.toList();
}

/// Due reviews grouped by day number, keeping only questions that still
/// exist in [days]. Indices are de-duplicated and sorted.
Map<int, List<int>> _dueByDay(List<DayData> days, ProgressStore progress) {
  final Map<int, DayData> byDay = <int, DayData>{
    for (final DayData day in days) day.day: day,
  };
  final Map<int, Set<int>> grouped = <int, Set<int>>{};
  for (final ReviewItem item in progress.dueReviews()) {
    final DayData? day = byDay[item.day];
    if (day == null ||
        item.index < 0 ||
        item.index >= day.questions.length) {
      continue;
    }
    grouped.putIfAbsent(item.day, () => <int>{}).add(item.index);
  }
  final List<int> dayNumbers = grouped.keys.toList()..sort();
  return <int, List<int>>{
    for (final int n in dayNumbers) n: grouped[n]!.toList()..sort(),
  };
}

/// Reviews scheduled for later (in allReviews but not due today).
int _upcomingCount(ProgressStore progress) {
  final Set<String> dueKeys = progress
      .dueReviews()
      .map((ReviewItem r) => '${r.day}:${r.index}')
      .toSet();
  return progress
      .allReviews()
      .where((ReviewItem r) => !dueKeys.contains('${r.day}:${r.index}'))
      .length;
}

/// One weak topic: wrong answers aggregated per (day, topic or subject).
class _WeakTopic {
  const _WeakTopic({
    required this.day,
    required this.name,
    required this.subject,
    required this.indices,
    required this.wrong,
    required this.answered,
  });

  final DayData day;
  final String name;
  final String subject;

  /// Every index of this topic in the day (for re-practice).
  final List<int> indices;
  final int wrong;
  final int answered;
}

List<_WeakTopic> _weakTopics(List<DayData> days, ProgressStore progress) {
  final List<_WeakTopic> out = <_WeakTopic>[];
  for (final DayData day in days) {
    final Map<int, int> answers = progress.answers(day.day);
    if (answers.isEmpty) {
      continue;
    }
    // All indices per topic name, plus its subject (first question wins).
    final Map<String, List<int>> indicesByName = <String, List<int>>{};
    final Map<String, String> subjectByName = <String, String>{};
    for (int i = 0; i < day.questions.length; i++) {
      final Question q = day.questions[i];
      final String name = q.topic ?? q.subject;
      indicesByName.putIfAbsent(name, () => <int>[]).add(i);
      subjectByName.putIfAbsent(name, () => q.subject);
    }
    final Map<String, int> wrongByName = <String, int>{};
    final Map<String, int> answeredByName = <String, int>{};
    answers.forEach((int index, int chosen) {
      if (index < 0 || index >= day.questions.length) {
        return;
      }
      final Question q = day.questions[index];
      final String name = q.topic ?? q.subject;
      answeredByName[name] = (answeredByName[name] ?? 0) + 1;
      if (chosen != q.answer) {
        wrongByName[name] = (wrongByName[name] ?? 0) + 1;
      }
    });
    wrongByName.forEach((String name, int wrong) {
      out.add(
        _WeakTopic(
          day: day,
          name: name,
          subject: subjectByName[name] ?? name,
          indices: indicesByName[name] ?? <int>[],
          wrong: wrong,
          answered: answeredByName[name] ?? wrong,
        ),
      );
    });
  }
  out.sort((_WeakTopic a, _WeakTopic b) {
    final int byWrong = b.wrong.compareTo(a.wrong);
    if (byWrong != 0) {
      return byWrong;
    }
    final int byRatio =
        (b.wrong / b.answered).compareTo(a.wrong / a.answered);
    if (byRatio != 0) {
      return byRatio;
    }
    final int byDay = a.day.day.compareTo(b.day.day);
    return byDay != 0 ? byDay : a.name.compareTo(b.name);
  });
  return out;
}

/// One bookmarked (flagged) question.
class _Bookmark {
  const _Bookmark({required this.day, required this.index});

  final DayData day;
  final int index;

  Question get question => day.questions[index];
}

List<_Bookmark> _bookmarks(List<DayData> days, ProgressStore progress) {
  final List<_Bookmark> out = <_Bookmark>[];
  for (final DayData day in days) {
    final List<int> flagged = progress.flags(day.day).toList()..sort();
    for (final int index in flagged) {
      if (index >= 0 && index < day.questions.length) {
        out.add(_Bookmark(day: day, index: index));
      }
    }
  }
  return out;
}

/// Back button + title row, same pattern as the other screens.
class _Header extends StatelessWidget {
  const _Header({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            RoundBackButton(onPressed: () => Navigator.of(context).pop()),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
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
        if (subtitle != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            subtitle!,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFFFFE600),
              shadows: floatShadow,
            ),
          ),
        ],
      ],
    );
  }
}

/// Rainbow scaffold shell shared by every library sub-screen.
class _Shell extends StatelessWidget {
  const _Shell({
    required this.kind,
    required this.texture,
    required this.title,
    this.subtitle,
    required this.child,
  });

  final BgKind kind;
  final String texture;
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RainbowBackground(
        kind: kind,
        texture: texture,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _Header(title: title, subtitle: subtitle),
                const SizedBox(height: 16),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 19,
          height: 1.5,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          shadows: floatShadow,
        ),
      ),
    );
  }
}

/// One tappable text row floating on the gradient — no card box, just a
/// hairline under it.
class _ListRow extends StatelessWidget {
  const _ListRow({
    required this.title,
    required this.onTap,
    this.subtitle,
    this.trailing,
    this.trailingColor,
    this.leading,
    this.leadingColor,
  });

  final String title;
  final VoidCallback onTap;
  final String? subtitle;
  final String? trailing;
  final Color? trailingColor;
  final String? leading;
  final Color? leadingColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: Colors.white.withValues(alpha: 0.35),
            ),
          ),
        ),
        child: Row(
          children: <Widget>[
            if (leading != null) ...<Widget>[
              Text(
                leading!,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: leadingColor ?? ink,
                  shadows: floatShadow,
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: ink,
                      shadows: floatShadow,
                    ),
                  ),
                  if (subtitle != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        shadows: floatShadow,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...<Widget>[
              const SizedBox(width: 10),
              Text(
                trailing!,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: trailingColor ?? ink,
                  shadows: floatShadow,
                ),
              ),
            ],
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, size: 24, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

/// 'আমার পড়া' hub: today's spaced-repetition review, weak topics, topic
/// search, bookmarks and the syllabus map — all floating on the rainbow,
/// no cards.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({
    super.key,
    required this.days,
    required this.progress,
  });

  final List<DayData> days;
  final ProgressStore progress;

  @override
  Widget build(BuildContext context) {
    final int dueCount = _dueByDay(days, progress)
        .values
        .fold(0, (int sum, List<int> list) => sum + list.length);
    final int weakCount = _weakTopics(days, progress).length;
    final int topicCount = _topicRefs(days).length;
    final int bookmarkCount = _bookmarks(days, progress).length;

    return Scaffold(
      body: RainbowBackground(
        kind: BgKind.home,
        texture: '★',
        child: SafeArea(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints box) {
              // No scrolling on the hub: scale down on short phones.
              final double s =
                  (box.maxHeight / 800).clamp(0.78, 1.0).toDouble();
              Widget entry(String label, Widget screen) {
                return PillButton(
                  label: label,
                  fontSize: 19 * s,
                  verticalPadding: 16 * s,
                  onPressed: () => _push(context, screen),
                );
              }

              return Padding(
                padding: EdgeInsets.fromLTRB(22, 18 * s, 22, 22 * s),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const _Header(
                      title: 'আমার পড়া',
                      subtitle: 'রিভিউ · দুর্বল টপিক · বুকমার্ক — সব এক জায়গায়',
                    ),
                    const Spacer(),
                    entry(
                      'আজকের রিভিউ (${bn(dueCount)}টা বাকি)',
                      _ReviewScreen(days: days, progress: progress),
                    ),
                    SizedBox(height: 14 * s),
                    entry(
                      'দুর্বল টপিক (${bn(weakCount)}টা)',
                      _WeakTopicsScreen(days: days, progress: progress),
                    ),
                    SizedBox(height: 14 * s),
                    entry(
                      'টপিক খুঁজো (${bn(topicCount)}টা টপিক)',
                      _TopicSearchScreen(days: days, progress: progress),
                    ),
                    SizedBox(height: 14 * s),
                    entry(
                      'বুকমার্ক করা প্রশ্ন (${bn(bookmarkCount)}টা)',
                      _BookmarksScreen(days: days, progress: progress),
                    ),
                    SizedBox(height: 14 * s),
                    entry(
                      'সিলেবাস ম্যাপ (${bn(topicCount)}টা টপিক)',
                      _SyllabusScreen(days: days, progress: progress),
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

/// Due spaced-repetition questions, grouped by day.
class _ReviewScreen extends StatelessWidget {
  const _ReviewScreen({required this.days, required this.progress});

  final List<DayData> days;
  final ProgressStore progress;

  @override
  Widget build(BuildContext context) {
    final Map<int, List<int>> due = _dueByDay(days, progress);
    final Map<int, DayData> byDay = <int, DayData>{
      for (final DayData day in days) day.day: day,
    };
    final int total =
        due.values.fold(0, (int sum, List<int> list) => sum + list.length);
    final int upcoming = _upcomingCount(progress);
    final String upcomingText = upcoming > 0
        ? 'সামনে আরও ${bn(upcoming)}টা রিভিউ আসছে।'
        : 'সামনে কোনো রিভিউ নেই।';

    return _Shell(
      kind: BgKind.home,
      texture: '↻',
      title: 'আজকের রিভিউ',
      subtitle: total > 0 ? 'আজ মোট ${bn(total)}টা প্রশ্ন বাকি' : null,
      child: due.isEmpty
          ? _EmptyMessage('আজ রিভিউ বাকি নেই 🎉\n$upcomingText')
          : ListView(
              children: <Widget>[
                for (final MapEntry<int, List<int>> group
                    in due.entries) ...<Widget>[
                  PillButton(
                    label: 'দিন ${bn(group.key)} · '
                        '${bn(group.value.length)}টা প্রশ্ন',
                    fontSize: 18,
                    verticalPadding: 15,
                    onPressed: () => _push(
                      context,
                      QuizScreen(
                        day: byDay[group.key]!,
                        progress: progress,
                        onlyIndices: group.value,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                const SizedBox(height: 6),
                Text(
                  upcomingText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    shadows: floatShadow,
                  ),
                ),
              ],
            ),
    );
  }
}

/// Topics with the most wrong answers first; tap to re-practise the topic.
class _WeakTopicsScreen extends StatelessWidget {
  const _WeakTopicsScreen({required this.days, required this.progress});

  final List<DayData> days;
  final ProgressStore progress;

  @override
  Widget build(BuildContext context) {
    final List<_WeakTopic> weak = _weakTopics(days, progress);
    return _Shell(
      kind: BgKind.home,
      texture: '!',
      title: 'দুর্বল টপিক',
      subtitle: weak.isEmpty
          ? null
          : 'সবচেয়ে বেশি ভুল যেখানে, সেটা আগে',
      child: weak.isEmpty
          ? const _EmptyMessage(
              'এখনো কোনো ভুল হয়নি 🎉\n'
              'অনুশীলনে ভুল হলে সেই টপিক এখানে আসবে।',
            )
          : ListView(
              children: <Widget>[
                for (final _WeakTopic topic in weak)
                  _ListRow(
                    title: topic.name,
                    subtitle:
                        '${topic.subject} · দিন ${bn(topic.day.day)}',
                    trailing:
                        'ভুল ${bn(topic.wrong)}/${bn(topic.answered)}',
                    trailingColor: const Color(0xFFC62828),
                    leading: subjectGlyph(topic.subject),
                    leadingColor: subjectColor(topic.subject),
                    onTap: () => _push(
                      context,
                      QuizScreen(
                        day: topic.day,
                        progress: progress,
                        onlyIndices: topic.indices,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// Search every topic across all days; tap opens its lesson.
class _TopicSearchScreen extends StatefulWidget {
  const _TopicSearchScreen({required this.days, required this.progress});

  final List<DayData> days;
  final ProgressStore progress;

  @override
  State<_TopicSearchScreen> createState() => _TopicSearchScreenState();
}

class _TopicSearchScreenState extends State<_TopicSearchScreen> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String query = _query.trim().toLowerCase();
    final List<_TopicRef> topics = _topicRefs(widget.days)
        .where(
          (_TopicRef ref) =>
              query.isEmpty || ref.topic.toLowerCase().contains(query),
        )
        .toList();

    return _Shell(
      kind: BgKind.home,
      texture: '?',
      title: 'টপিক খুঁজো',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TextField(
            controller: _controller,
            onChanged: (String value) => setState(() => _query = value),
            cursorColor: ink,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
            decoration: InputDecoration(
              hintText: 'টপিকের নাম লিখো…',
              hintStyle: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: ink.withValues(alpha: 0.45),
              ),
              prefixIcon: const Icon(Icons.search, color: ink),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.75),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.95),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.95),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: const BorderSide(color: Colors.white, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${bn(topics.length)}টা টপিক',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFFFFE600),
              shadows: floatShadow,
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: topics.isEmpty
                ? const _EmptyMessage('এই নামে কোনো টপিক পাওয়া যায়নি।')
                : ListView(
                    children: <Widget>[
                      for (final _TopicRef ref in topics)
                        _ListRow(
                          title: ref.topic,
                          subtitle: '${ref.subject} · '
                              'দিন ${bn(ref.day.day)}',
                          leading: subjectGlyph(ref.subject),
                          leadingColor: subjectColor(ref.subject),
                          onTap: () => _push(
                            context,
                            LessonScreen(
                              question: ref.first,
                              day: ref.day,
                              progress: widget.progress,
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Bookmarked (flagged) questions across all days; tap to practise one.
class _BookmarksScreen extends StatelessWidget {
  const _BookmarksScreen({required this.days, required this.progress});

  final List<DayData> days;
  final ProgressStore progress;

  @override
  Widget build(BuildContext context) {
    final List<_Bookmark> bookmarks = _bookmarks(days, progress);
    return _Shell(
      kind: BgKind.home,
      texture: '🔖',
      title: 'বুকমার্ক করা প্রশ্ন',
      subtitle: bookmarks.isEmpty
          ? null
          : 'মোট ${bn(bookmarks.length)}টা প্রশ্ন',
      child: bookmarks.isEmpty
          ? const _EmptyMessage(
              'এখনো কোনো প্রশ্ন বুকমার্ক করা হয়নি।\n'
              'অনুশীলনের সময় পতাকা চাপলেই এখানে আসবে।',
            )
          : ListView(
              children: <Widget>[
                for (final _Bookmark bookmark in bookmarks)
                  _ListRow(
                    title: bookmark.question.text,
                    subtitle: '${bookmark.question.subject} · '
                        'দিন ${bn(bookmark.day.day)}',
                    leading: subjectGlyph(bookmark.question.subject),
                    leadingColor: subjectColor(bookmark.question.subject),
                    onTap: () => _push(
                      context,
                      QuizScreen(
                        day: bookmark.day,
                        progress: progress,
                        onlyIndices: <int>[bookmark.index],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// Every topic grouped by subject, with its done/running/pending state.
class _SyllabusScreen extends StatelessWidget {
  const _SyllabusScreen({required this.days, required this.progress});

  final List<DayData> days;
  final ProgressStore progress;

  @override
  Widget build(BuildContext context) {
    final Map<String, List<_TopicRef>> grouped =
        <String, List<_TopicRef>>{};
    for (final _TopicRef ref in _topicRefs(days)) {
      grouped.putIfAbsent(ref.subject, () => <_TopicRef>[]).add(ref);
    }
    final List<String> subjects = <String>[
      for (final String subject in _subjectOrder)
        if (grouped.containsKey(subject)) subject,
      for (final String subject in grouped.keys)
        if (!_subjectOrder.contains(subject)) subject,
    ];
    final int totalTopics =
        grouped.values.fold(0, (int sum, List<_TopicRef> l) => sum + l.length);

    return _Shell(
      kind: BgKind.home,
      texture: '✓',
      title: 'সিলেবাস ম্যাপ',
      subtitle:
          totalTopics > 0 ? 'মোট ${bn(totalTopics)}টা টপিক' : null,
      child: subjects.isEmpty
          ? const _EmptyMessage('এখনো কোনো টপিক যোগ হয়নি।')
          : ListView(
              children: <Widget>[
                for (final String subject in subjects) ...<Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 14, bottom: 2),
                    child: Text(
                      '${subjectGlyph(subject)} $subject '
                      '(${bn(grouped[subject]!.length)})',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        color: subjectColor(subject),
                        shadows: floatShadow,
                      ),
                    ),
                  ),
                  for (final _TopicRef ref in grouped[subject]!)
                    _syllabusRow(context, ref),
                ],
              ],
            ),
    );
  }

  Widget _syllabusRow(BuildContext context, _TopicRef ref) {
    final Map<int, int> answers = progress.answers(ref.day.day);
    final int done =
        ref.indices.where((int i) => answers.containsKey(i)).length;
    final int total = ref.indices.length;
    final String state;
    final Color stateColor;
    if (done >= total) {
      state = '✓ শেষ';
      stateColor = const Color(0xFF1B7A43);
    } else if (done > 0) {
      state = 'চলছে ${bn(done)}/${bn(total)}';
      stateColor = const Color(0xFFFFE600);
    } else {
      state = 'বাকি';
      stateColor = Colors.white.withValues(alpha: 0.85);
    }
    return _ListRow(
      title: ref.topic,
      subtitle: 'দিন ${bn(ref.day.day)} · ${bn(total)}টা প্রশ্ন',
      trailing: state,
      trailingColor: stateColor,
      onTap: () => _push(
        context,
        LessonScreen(
          question: ref.first,
          day: ref.day,
          progress: progress,
        ),
      ),
    );
  }
}
