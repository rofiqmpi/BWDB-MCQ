import 'package:flutter/material.dart';

import 'models.dart';
import 'widgets.dart';

/// Topic lesson screen. Exception to the app's no-scroll rule (user
/// direction 2026-12-29): lessons are long and complete (types, rules,
/// many examples, traps), so this screen scrolls — and the rainbow
/// background gradient + '?' texture are INSIDE the scrollable content,
/// so the background scrolls together with the text, never fixed behind.
/// The round 3D back button stays fixed and reachable at the top.
class LessonScreen extends StatelessWidget {
  const LessonScreen({super.key, required this.question});

  final Question question;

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
              fontSize: heading ? 21 : 17.5,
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
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(22, 76, 22, 40),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              q.topic ?? 'টপিকটা শিখো',
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w900,
                                color: ink,
                                shadows: floatShadow,
                              ),
                            ),
                            const SizedBox(height: 6),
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
          // Fixed header while scrolling: back button + topic name.
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
              child: Row(
                children: <Widget>[
                  RoundBackButton(
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      q.topic ?? 'টপিকটা শিখো',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: ink,
                        shadows: floatShadow,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
