import 'package:flutter/material.dart';

import 'data_service.dart';
import 'day_screen.dart';
import 'library_screen.dart';
import 'models.dart';
import 'update_check.dart';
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
            DayHubScreen(day: day, progress: progress),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: <Widget>[
          RainbowBackground(
        kind: BgKind.home,
        child: SafeArea(
          child: ValueListenableBuilder<List<DayData>>(
            valueListenable: days,
            builder: (BuildContext context, List<DayData> list, _) {
              final DayData latest = list.last;
              return LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) {
                  // No scrolling anywhere: everything scales to fit one
                  // screen, even short phones (~360x640).
                  final double s =
                      (box.maxHeight / 800).clamp(0.72, 1.0).toDouble();
                  return Padding(
                    padding: EdgeInsets.fromLTRB(22, 18 * s, 22, 22 * s),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.asset(
                                'assets/logo.png',
                                width: 52 * s,
                                height: 52 * s,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'BWDB MCQ',
                                  style: TextStyle(
                                    fontSize: 24 * s,
                                    fontWeight: FontWeight.w900,
                                    color: ink,
                                    shadows: floatShadow,
                                  ),
                                ),
                                Text(
                                  'অফিস সহায়ক পরীক্ষা',
                                  style: TextStyle(
                                    fontSize: 15 * s,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    shadows: floatShadow,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        SizedBox(height: 34 * s),
                        Text(
                          'প্রতিদিন ১০০টা\nপ্রশ্ন, ব্যস!',
                          style: TextStyle(
                            fontSize: 44 * s,
                            height: 1.15,
                            fontWeight: FontWeight.w900,
                            color: ink,
                            shadows: floatShadow,
                          ),
                        ),
                        SizedBox(height: 14 * s),
                        Text(
                          'বাংলা, ইংরেজি, গণিত, সাধারণ জ্ঞান — ২৫টা করে। '
                          'উত্তরে চাপ দিলেই ঠিক/ভুল আর ব্যাখ্যা। '
                          'প্রতিদিন সকালে নতুন দিনের প্রশ্ন।',
                          style: TextStyle(
                            fontSize: 16 * s,
                            height: 1.45,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            shadows: floatShadow,
                          ),
                        ),
                        const Spacer(),
                        PillButton(
                          label: _continueLabel(latest),
                          fontSize: 21 * s,
                          verticalPadding: 19 * s,
                          onPressed: () => _openDay(context, latest),
                        ),
                        SizedBox(height: 18 * s),
                        PillButton(
                          label: 'সব দিন দেখো',
                          fontSize: 20 * s,
                          verticalPadding: 19 * s,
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
                        SizedBox(height: 24 * s),
                        _Slogan(scale: s),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
          ),
          const UpdateNotice(scale: 1),
        ],
      ),
    );
  }
}

class _Slogan extends StatelessWidget {
  const _Slogan({this.scale = 1});

  final double scale;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
        Text(
          'প্রতিদিন অনুশীলন করো',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 21 * scale,
            fontWeight: FontWeight.w800,
            color: ink,
            shadows: floatShadow,
          ),
        ),
        SizedBox(height: 4 * scale),
        Text(
          'অল্প অল্প করে এগিয়ে যাও',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16 * scale,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            shadows: floatShadow,
          ),
        ),
        SizedBox(height: 4 * scale),
        Text(
          'সাফল্য আসবেই একদিন',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13 * scale,
            fontWeight: FontWeight.w700,
            color: Color(0xFFFFE600),
            shadows: floatShadow,
          ),
        ),
        ],
      ),
    );
  }
}

/// Every day ever published, newest first — one 3D pill per day.
/// No scrolling: days are paginated, six per page, with আগের/পরের
/// page buttons so the screen always fits as days accumulate.
class DaysScreen extends StatefulWidget {
  const DaysScreen({
    super.key,
    required this.days,
    required this.progress,
  });

  final ValueNotifier<List<DayData>> days;
  final ProgressStore progress;

  @override
  State<DaysScreen> createState() => _DaysScreenState();
}

class _DaysScreenState extends State<DaysScreen> {
  static const int _perPage = 6;
  int _page = 0;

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
                const SizedBox(height: 18),
                // Library hub: review / weak topics / search /
                // bookmarks / syllabus. Home stays minimal; this
                // lives on the all-days screen.
                ValueListenableBuilder<List<DayData>>(
                  valueListenable: widget.days,
                  builder: (BuildContext context, List<DayData> list, _) {
                    final int due = widget.progress.dueReviews().length;
                    return PillButton(
                      label: due > 0
                          ? 'আমার পড়া · আজ রিভিউ ${bn(due)}টা বাকি'
                          : 'আমার পড়া · রিভিউ, দুর্বল টপিক, খুঁজো',
                      fontSize: 18,
                      verticalPadding: 14,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (BuildContext context) => LibraryScreen(
                              days: list,
                              progress: widget.progress,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: ValueListenableBuilder<List<DayData>>(
                    valueListenable: widget.days,
                    builder: (BuildContext context, List<DayData> list, _) {
                      final List<DayData> reversed =
                          list.reversed.toList();
                      final int pages =
                          (reversed.length + _perPage - 1) ~/ _perPage;
                      final int page =
                          _page.clamp(0, pages - 1).toInt();
                      final List<DayData> slice = reversed
                          .skip(page * _perPage)
                          .take(_perPage)
                          .toList();
                      return Column(
                        children: <Widget>[
                          for (int i = 0; i < slice.length; i++) ...<Widget>[
                            if (i > 0) const SizedBox(height: 14),
                            PillButton(
                              label: _label(slice[i]),
                              fontSize: 19,
                              verticalPadding: 15,
                              onPressed: () => _open(slice[i]),
                            ),
                          ],
                          const Spacer(),
                          if (pages > 1)
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                _PageButton(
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
                                _PageButton(
                                  label: 'পরের →',
                                  enabled: page < pages - 1,
                                  onTap: () =>
                                      setState(() => _page = page + 1),
                                ),
                              ],
                            ),
                        ],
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

  String _label(DayData day) {
    final int? best = widget.progress.best(day.day);
    return 'দিন ${bn(day.day)} · ${day.date} · '
        '${bn(day.questions.length)} প্রশ্ন'
        '${best == null ? '' : ' · সেরা ${bn(best)}'}';
  }

  void _open(DayData day) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) =>
            DayHubScreen(day: day, progress: widget.progress),
      ),
    );
  }
}

class _PageButton extends StatelessWidget {
  const _PageButton({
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
