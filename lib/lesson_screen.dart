import 'package:flutter/material.dart';

import 'data_service.dart';
import 'models.dart';
import 'quiz_screen.dart';
import 'widgets.dart';

/// Topic lesson screen. Exception to the app's no-scroll rule (user
/// direction 2026-12-29): lessons are long and complete (types, rules,
/// many examples, traps), so this screen scrolls — and the rainbow
/// background gradient + '?' texture are INSIDE the scrollable content,
/// so the background scrolls together with the text, never fixed behind.
/// The round 3D back button stays fixed and reachable at the top.
class LessonScreen extends StatefulWidget {
  const LessonScreen({
    super.key,
    required this.question,
    this.day,
    this.progress,
  });

  final Question question;

  /// When given, the lesson ends with a mini-test of up to 5 questions
  /// from this topic.
  final DayData? day;
  final ProgressStore? progress;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  final ScrollController _scroll = ScrollController();
  double _t = 0; // 0 = big title under back button, 1 = in header

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final double t = (_scroll.offset / 90).clamp(0.0, 1.0);
      if (t != _t) setState(() => _t = t);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Question get question => widget.question;

  /// Up to 5 question indices of this topic within the day.
  List<int> _miniTestIndices() {
    final DayData? day = widget.day;
    if (day == null || widget.progress == null) return <int>[];
    final List<int> out = <int>[];
    for (int i = 0; i < day.questions.length && out.length < 5; i++) {
      if (day.questions[i].topic == question.topic &&
          question.topic != null) {
        out.add(i);
      }
    }
    return out;
  }


  bool _isHeading(String line) {
    // Strip leading emoji/bullets (e.g. '🔹 সহজে বোঝো', '📘 শতকরা').
    final String t = line
        .trim()
        .replaceFirst(RegExp(r'^[^\p{L}]+', unicode: true), '')
        .trim();
    if (t.isEmpty || t.length > 42) {
      return false;
    }
    const List<String> heads = <String>[
      'সহজে বোঝো',
      'প্রকারভেদ',
      'নিয়ম',
      'সূত্র',
      'উদাহরণ',
      'ব্যতিক্রম',
      'ফাঁদ',
      'Shortcut',
      'শর্টকাট',
      'নিজে যাচাই',
      'মনে রাখো',
      'তালিকা',
      'কী কী ধরনের',
      'সব সূত্র',
    ];
    return heads.any((String h) => t.startsWith(h));
  }

  List<Widget> _lessonWidgets(String text) {
    final List<Widget> out = <Widget>[];
    for (final String para in text.split(RegExp(r'\n+'))) {
      final String p = para.trim();
      if (p.isEmpty) {
        continue;
      }
      final bool heading = _isHeading(p);
      out.add(
        Padding(
          padding: EdgeInsets.only(top: heading ? 22 : 12),
          child: Text(
            p,
            style: TextStyle(
              fontFamily: 'SolaimanLipi',
              fontSize: heading ? 23 : 19.5,
              height: 1.6,
              fontWeight: heading ? FontWeight.w900 : FontWeight.w600,
              color: heading ? const Color(0xFF312E81) : ink,
              shadows: floatShadow,
            ),
          ),
        ),
      );
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final Question q = question;
    final double screenH = MediaQuery.sizeOf(context).height;
    return Scaffold(
      body: Stack(
        children: <Widget>[
          // Scrollable lesson; gradient + veil + texture live inside the
          // scroll content, so the background moves with the text.
          SingleChildScrollView(
            controller: _scroll,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: screenH),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      for (int i = 0; i < 6; i++) ...rainbow,
                    ],
                  ),
                ),
                child: Stack(
                  children: <Widget>[
                    const Positioned.fill(
                      child: ColoredBox(color: Color(0x4DFFFFFF)),
                    ),
                    Positioned(
                      top: 120,
                      right: -70,
                      child: IgnorePointer(
                        child: Transform.rotate(
                          angle: -0.28,
                          child: Text(
                          '?',
                          style: TextStyle(
                            fontSize: 520,
                            height: 1,
                            fontWeight: FontWeight.w900,
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                          ),
                        ),
                      ),
                    ),
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(22, 76, 22, 40),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            SizedBox(
                              height: (q.topic ?? '').length > 16 ? 96 : 52,
                            ),
                            Text(
                              '${q.subject} · পুরো টপিকটা সহজ করে পড়ো',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFFFFE600),
                                shadows: floatShadow,
                              ),
                            ),
                            ..._lessonWidgets(q.lesson ?? ''),
                            const SizedBox(height: 34),
                            if (_miniTestIndices().isNotEmpty) ...<Widget>[
                              PillButton(
                                label: 'ছোট্ট পরীক্ষা দাও '
                                    '(${bn(_miniTestIndices().length)}টা প্রশ্ন) ✎',
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (BuildContext context) =>
                                          QuizScreen(
                                        day: widget.day!,
                                        progress: widget.progress!,
                                        onlyIndices: _miniTestIndices(),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 14),
                            ],
                            PillButton(
                              label: 'পড়া শেষ ✓ ফিরে যাও',
                              onPressed: () =>
                                  Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Solid (opaque) header bar: back button fixed; the ONE topic
          // title morphs from big-under-button into the header on scroll.
          // Header background = exact top slice of the screen
          // background (same gradient, same veil), clipped to the
          // header height, so it blends invisibly.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ClipRect(
              child: SizedBox(
                height: 76 + MediaQuery.paddingOf(context).top,
                child: OverflowBox(
                  alignment: Alignment.topCenter,
                  maxHeight: screenH,
                  child: SizedBox(
                    height: screenH,
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: <Color>[
                                for (int i = 0; i < 6; i++) ...rainbow,
                              ],
                            ),
                          ),
                        ),
                        const ColoredBox(color: Color(0x4DFFFFFF)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
              child: Row(
                children: <Widget>[
                  RoundBackButton(
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),
          // Morphing title (single instance, never duplicated).
          SafeArea(
            child: IgnorePointer(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  22 + 60 * _t,
                  84 - 56 * _t,
                  22,
                  0,
                ),
                child: Text(
                  q.topic ?? 'টপিকটা শিখো',
                  maxLines: _t > 0.5 ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 30 - 6 * _t,
                    fontWeight: FontWeight.w900,
                    color: ink,
                    shadows: floatShadow,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
