import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'data_service.dart';
import 'models.dart';
import 'quiz_screen.dart';
import 'widgets.dart';

/// Result screen — fits one phone screen, never scrolls. Wrong answers
/// are reviewed one at a time on their own pager screen.
class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.day,
    required this.progress,
    required this.answers,
    required this.indices,
    this.elapsedSeconds,
    this.examMode = false,
  });

  final DayData day;
  final ProgressStore progress;
  final Map<int, int> answers;
  final List<int> indices;
  final int? elapsedSeconds;

  /// Exam results apply negative marking (-0.25 per wrong answer);
  /// practice results do not.
  final bool examMode;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  int _wrongPos = 0;
  DayData get day => widget.day;
  ProgressStore get progress => widget.progress;
  Map<int, int> get answers => widget.answers;
  List<int> get indices => widget.indices;
  int? get elapsedSeconds => widget.elapsedSeconds;
  bool get examMode => widget.examMode;

  int get _score => indices
      .where((int i) => answers[i] == day.questions[i].answer)
      .length;

  int get _wrongAnswered => indices
      .where((int i) =>
          answers.containsKey(i) && answers[i] != day.questions[i].answer)
      .length;

  int get _unanswered =>
      indices.where((int i) => !answers.containsKey(i)).length;

  /// Net score: exam deducts 0.25 per wrong answer (unanswered = 0).
  double get _netScore =>
      examMode ? _score - 0.25 * _wrongAnswered : _score.toDouble();

  String get _scoreText {
    final double v = _netScore;
    final String raw = v == v.roundToDouble()
        ? v.toInt().toString()
        : v.toStringAsFixed(2).replaceAll(RegExp(r'0$'), '');
    return bn(raw);
  }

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
    final double ratio =
        indices.isEmpty ? 0 : _netScore / indices.length;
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
    final double ratio = indices.isEmpty
        ? 0
        : (_netScore / indices.length).clamp(0.0, 1.0).toDouble();
    final List<MapEntry<String, List<int>>> subjects =
        _bySubject.entries.toList();
    return Scaffold(
      body: RainbowBackground(
        kind: BgKind.result,
        texture: '✓',
        textureAlignment: Alignment.bottomRight,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints box) {
              final double s =
                  (box.maxHeight / 800).clamp(0.74, 1.0).toDouble();
              return Padding(
                padding: EdgeInsets.fromLTRB(22, 16 * s, 22, 20 * s),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        RoundBackButton(
                          onPressed: () =>
                              Navigator.of(context).popUntil(
                                  (Route<dynamic> r) => r.isFirst),
                        ),
                        const SizedBox(width: 14),
                        Text(
                          'ফলাফল · দিন ${bn(day.day)}',
                          style: TextStyle(
                            fontSize: 25 * s,
                            fontWeight: FontWeight.w900,
                            color: ink,
                            shadows: floatShadow,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 14 * s),
                    Center(child: _ScoreRing(ratio: ratio, scoreText: _scoreText,
                        total: indices.length, size: 165 * s)),
                    SizedBox(height: 10 * s),
                    Center(
                      child: Text(
                        _message,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18 * s,
                          fontWeight: FontWeight.w900,
                          color: ink,
                          shadows: floatShadow,
                        ),
                      ),
                    ),
                    SizedBox(height: 4 * s),
                    Center(
                      child: Text(
                        examMode
                            ? 'ঠিক ${bn(_score)} · ভুল ${bn(_wrongAnswered)} '
                                '· উত্তর দাওনি ${bn(_unanswered)} · '
                                'ভুলে -${bn('0.25')} করে কাটা'
                            : 'ঠিক ${bn(_score)} · ভুল ${bn(_wrongAnswered)} '
                                '· উত্তর দাওনি ${bn(_unanswered)}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14 * s,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          shadows: floatShadow,
                        ),
                      ),
                    ),
                    if (elapsedSeconds != null) ...<Widget>[
                      SizedBox(height: 4 * s),
                      Center(
                        child: Text(
                          'সময় লেগেছে ${bn(elapsedSeconds! ~/ 60)} মিনিট '
                          '${bn(elapsedSeconds! % 60)} সেকেন্ড',
                          style: TextStyle(
                            fontSize: 14 * s,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            shadows: floatShadow,
                          ),
                        ),
                      ),
                    ],
                    SizedBox(height: 16 * s),
                    // Subject rows with progress lines, like the
                    // approved result design.
                    for (final MapEntry<String, List<int>> e in subjects)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 5 * s),
                        child: Row(
                          children: <Widget>[
                            SizedBox(
                              width: 105 * s,
                              child: Text(
                                e.key,
                                style: TextStyle(
                                  fontSize: 16 * s,
                                  fontWeight: FontWeight.w800,
                                  color: ink,
                                  shadows: floatShadow,
                                ),
                              ),
                            ),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: e.value[1] == 0
                                      ? 0
                                      : e.value[0] / e.value[1],
                                  minHeight: 5 * s,
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.45),
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                          Color(0xFFFFE600)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Text(
                              '${bn(e.value[0])}/${bn(e.value[1])}',
                              style: TextStyle(
                                fontSize: 16 * s,
                                fontWeight: FontWeight.w900,
                                color: ink,
                                shadows: floatShadow,
                              ),
                            ),
                          ],
                        ),
                      ),
                    SizedBox(height: 18 * s),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        _LinkText(
                          label: 'ভুলগুলো আবার দাও',
                          scale: s,
                          underline: true,
                          onTap: _wrong.isEmpty
                              ? null
                              : () {
                                  Navigator.of(context).pushReplacement(
                                    MaterialPageRoute<void>(
                                      builder: (BuildContext context) =>
                                          QuizScreen(
                                        day: day,
                                        progress: progress,
                                        onlyIndices: _wrong,
                                      ),
                                    ),
                                  );
                                },
                        ),
                        _LinkText(
                          label: 'সব দিন দেখো',
                          scale: s,
                          onTap: () => Navigator.of(context).popUntil(
                            (Route<dynamic> r) => r.isFirst,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12 * s),
                    Center(
                      child: _LinkText(
                        label: 'পুরো দিন আবার দাও',
                        scale: s,
                        onTap: () async {
                          await progress.resetDay(day.day);
                          if (!context.mounted) return;
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute<void>(
                              builder: (BuildContext context) =>
                                  QuizScreen(day: day, progress: progress),
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(height: 20 * s),
                    if (_wrong.isEmpty)
                      Center(
                        child: Text(
                          'কোনো ভুল নেই — সব ঠিক! 🎉',
                          style: TextStyle(
                            fontSize: 18 * s,
                            fontWeight: FontWeight.w900,
                            color: ink,
                            shadows: floatShadow,
                          ),
                        ),
                      )
                    else
                      Center(
                        child: _LinkText(
                          label: 'ভুলগুলো দেখে নাও (${bn(_wrong.length)}টা)',
                          scale: s,
                          underline: true,
                          onTap: () => _showWrongPopup(context, s),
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

  void _showWrongPopup(BuildContext context, double s) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setSheet) => Container(
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.78,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                for (final Color c in rainbow)
                  Color.lerp(c, Colors.white, 0.45)!,
              ],
            ),
            borderRadius: BorderRadius.circular(28),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x55000000),
                blurRadius: 24,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: _wrongReview(s, setSheet),
        ),
      ),
    );
  }

  Widget _wrongReview(double s, StateSetter setSheet) {
    const List<String> keys = <String>['ক', 'খ', 'গ', 'ঘ'];
    final int qi = _wrong[_wrongPos.clamp(0, _wrong.length - 1)];
    final Question q = day.questions[qi];
    final int? chosen = answers[qi];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'ভুলগুলো দেখে নাও (${bn(_wrong.length)}টা)',
          style: TextStyle(
            fontSize: 18 * s,
            fontWeight: FontWeight.w900,
            color: ink,
            shadows: floatShadow,
          ),
        ),
        SizedBox(height: 8 * s),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${bn(_wrongPos + 1)}. ${q.text}',
                  style: TextStyle(
                    fontSize: 16 * s,
                    height: 1.4,
                    fontWeight: FontWeight.w800,
                    color: ink,
                    shadows: floatShadow,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  chosen == null
                      ? 'উত্তর দাওনি'
                      : 'তোমার উত্তর: ${keys[chosen]}. ${q.options[chosen]}',
                  style: TextStyle(
                    fontSize: 15 * s,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFB00020),
                    shadows: floatShadow,
                  ),
                ),
                Text(
                  'সঠিক: ${keys[q.answer]}. ${q.options[q.answer]}',
                  style: TextStyle(
                    fontSize: 15 * s,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0B6E2F),
                    shadows: floatShadow,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  q.explanation,
                  style: TextStyle(
                    fontFamily: 'SolaimanLipi',
                    fontSize: 16 * s,
                    height: 1.5,
                    fontWeight: FontWeight.w600,
                    color: ink,
                    shadows: floatShadow,
                  ),
                ),
              ],
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            _PagerText(
              label: '← আগের ভুল',
              enabled: _wrongPos > 0,
              onTap: () => setSheet(() => _wrongPos--),
            ),
            Text(
              '${bn(_wrongPos + 1)}/${bn(_wrong.length)}',
              style: TextStyle(
                fontSize: 16 * s,
                fontWeight: FontWeight.w900,
                color: ink,
                shadows: floatShadow,
              ),
            ),
            _PagerText(
              label: 'পরের ভুল →',
              enabled: _wrongPos < _wrong.length - 1,
              onTap: () => setSheet(() => _wrongPos++),
            ),
          ],
        ),
      ],
    );
  }
}

class _LinkText extends StatelessWidget {
  const _LinkText({
    required this.label,
    required this.scale,
    required this.onTap,
    this.underline = false,
  });

  final String label;
  final double scale;
  final VoidCallback? onTap;
  final bool underline;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: underline
            ? const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Color(0xFFFFE600), width: 3),
                ),
              )
            : null,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 16 * scale,
            fontWeight: FontWeight.w900,
            color: underline ? const Color(0xFFFFE600) : ink,
            shadows: floatShadow,
          ),
        ),
      ),
    );
  }
}

/// Compact score ring: dark indigo inner disc so the white score and
/// yellow percent are always readable (never white-on-white).
class _ScoreRing extends StatelessWidget {
  const _ScoreRing({
    required this.ratio,
    required this.scoreText,
    required this.total,
    required this.size,
  });

  final double ratio;
  final String scoreText;
  final int total;
  final double size;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: ratio),
      duration: const Duration(milliseconds: 1200),
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double value, Widget? child) {
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              CustomPaint(
                size: Size(size, size),
                painter: _RingPainter(value),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    scoreText,
                    style: TextStyle(
                      fontSize: size * (scoreText.length > 2 ? 0.20 : 0.25),
                      fontWeight: FontWeight.w900,
                      color: ink,
                      shadows: floatShadow,
                    ),
                  ),
                  Text(
                    '${bn(total)}টির মধ্যে · ${bn((value * 100).round())}%',
                    style: TextStyle(
                      fontSize: size * 0.14,
                      fontWeight: FontWeight.w800,
                      color: ink,
                      shadows: floatShadow,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Beautiful gradient score ring: rainbow sweep, rounded caps,
/// soft 3D shadow, translucent track, transparent centre.
class _RingPainter extends CustomPainter {
  _RingPainter(this.ratio);

  final double ratio;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = size.width / 2 - 14;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);
    final Paint track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 17
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.45);
    canvas.drawCircle(center, radius, track);
    // Pale fill colour inside the ring.
    final Paint fill = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.white.withValues(alpha: 0.92);
    canvas.drawCircle(center, radius - 9, fill);
    if (ratio <= 0) return;
    final Paint shadow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 17
      ..strokeCap = StrokeCap.round
      ..color = Colors.black.withValues(alpha: 0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawArc(rect.shift(const Offset(0, 5)), -math.pi / 2,
        math.pi * 2 * ratio, false, shadow);
    // Pie-chart style fill wedge (as before).
    final Paint pie = Paint()
      ..style = PaintingStyle.fill
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
        colors: <Color>[
          for (final Color c in rainbow)
            Color.lerp(c, Colors.white, 0.45)!,
        ],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(rect);
    canvas.drawArc(
        rect, -math.pi / 2, math.pi * 2 * ratio, true, pie);
    final Paint ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.85);
    canvas.drawCircle(center, radius, ring);
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.ratio != ratio;
}

/// Wrong answers one at a time — ভুল ১/৪ pager, no scrolling.
class WrongReviewScreen extends StatefulWidget {
  const WrongReviewScreen({
    super.key,
    required this.day,
    required this.answers,
    required this.wrong,
  });

  final DayData day;
  final Map<int, int> answers;
  final List<int> wrong;

  @override
  State<WrongReviewScreen> createState() => _WrongReviewScreenState();
}

class _WrongReviewScreenState extends State<WrongReviewScreen> {
  static const List<String> _keys = <String>['ক', 'খ', 'গ', 'ঘ'];
  int _pos = 0;

  @override
  Widget build(BuildContext context) {
    final int qi = widget.wrong[_pos];
    final Question q = widget.day.questions[qi];
    final int? chosen = widget.answers[qi];
    final double width = MediaQuery.sizeOf(context).width - 44;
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
                Row(
                  children: <Widget>[
                    RoundBackButton(
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      'ভুল ${bn(_pos + 1)}/${bn(widget.wrong.length)}',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: ink,
                        shadows: floatShadow,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      q.subject,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFFE600),
                        shadows: floatShadow,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Flexible(
                  flex: 3,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.topLeft,
                      child: SizedBox(
                        width: width,
                        child: Text(
                          q.text,
                          style: const TextStyle(
                            fontSize: 25,
                            height: 1.3,
                            fontWeight: FontWeight.w900,
                            color: ink,
                            shadows: floatShadow,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  chosen == null
                      ? 'উত্তর দাওনি'
                      : 'তোমার উত্তর: ${_keys[chosen]}. '
                          '${q.options[chosen]}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFB00020),
                    shadows: floatShadow,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'সঠিক উত্তর: ${_keys[q.answer]}. '
                  '${q.options[q.answer]}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0B6E2F),
                    shadows: floatShadow,
                  ),
                ),
                const SizedBox(height: 14),
                Flexible(
                  flex: 2,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.topLeft,
                      child: SizedBox(
                        width: width,
                        child: Text(
                          q.explanation,
                          style: const TextStyle(
                            fontSize: 16,
                            height: 1.45,
                            fontWeight: FontWeight.w600,
                            color: ink,
                            shadows: floatShadow,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    _PagerText(
                      label: '← আগের',
                      enabled: _pos > 0,
                      onTap: () => setState(() => _pos--),
                    ),
                    _PagerText(
                      label: 'পরের →',
                      enabled: _pos < widget.wrong.length - 1,
                      onTap: () => setState(() => _pos++),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PagerText extends StatelessWidget {
  const _PagerText({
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
