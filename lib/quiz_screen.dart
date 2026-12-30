import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data_service.dart';
import 'lesson_screen.dart';
import 'models.dart';
import 'result_screen.dart';
import 'widgets.dart';

enum QuizMode { practice, exam }

class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.day,
    required this.progress,
    this.onlyIndices,
    this.initialMode = QuizMode.practice,
  });

  final DayData day;
  final ProgressStore progress;

  /// When set (retry-wrong), only these question indices are shown.
  final List<int>? onlyIndices;

  /// Day hub step 2 starts practice, step 3 starts exam directly.
  final QuizMode initialMode;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  static const List<String> _keys = <String>['ক', 'খ', 'গ', 'ঘ'];
  static const List<Color> _keyColors = <Color>[
    Color(0xFFFF3B30),
    Color(0xFF007AFF),
    Color(0xFF34C759),
    Color(0xFFAF52DE),
  ];

  late List<int> _order;
  late Map<int, int> _practiceAnswers;
  final Map<int, int> _examAnswers = <int, int>{};
  Map<int, int> get _answers =>
      _mode == QuizMode.exam ? _examAnswers : _practiceAnswers;
  late Set<int> _flags;
  QuizMode _mode = QuizMode.practice;
  int _pos = 0;
  int _elapsed = 0;
  int _remaining = 0;
  bool _submitted = false;
  Timer? _timer;
  Timer? _autoAdvance;
  final Set<int> _srRecorded = <int>{};

  List<Question> get _questions => widget.day.questions;
  int get _qi => _order[_pos];
  Question get _question => _questions[_qi];

  @override
  void initState() {
    super.initState();
    _order = widget.onlyIndices ??
        List<int>.generate(_questions.length, (int i) => i);
    _practiceAnswers = widget.progress.answers(widget.day.day);
    _flags = widget.progress.flags(widget.day.day);
    if (widget.onlyIndices != null) {
      for (final int i in _order) {
        _practiceAnswers.remove(i);
      }
    }
    _mode = widget.initialMode;
    if (_mode == QuizMode.exam) {
      if (!_restoreExam()) {
        _order.shuffle();
        _remaining = _examSeconds;
      }
      _startExamTimer();
    } else if (widget.onlyIndices == null) {
      // Resume where they left off (user direction 2026-12-30):
      // 70 solved, reopen, continue at 71 — never from the start.
      _pos = _resumePos();
    }
    _rememberActivity();
  }

  /// Practice resume position: the saved position if there is one,
  /// else the first unanswered question, else the start.
  int _resumePos() {
    final int? saved = widget.progress.practicePos(widget.day.day);
    if (saved != null && saved >= 0 && saved < _order.length) {
      return saved;
    }
    for (int i = 0; i < _order.length; i++) {
      if (!_practiceAnswers.containsKey(_order[i])) return i;
    }
    return 0;
  }

  /// Restore an interrupted exam (order, position, answers, time
  /// left). Returns false when there is nothing valid to restore.
  bool _restoreExam() {
    if (widget.onlyIndices != null) return false;
    final Map<String, dynamic>? state =
        widget.progress.examState(widget.day.day);
    if (state == null) return false;
    final List<int> order =
        ((state['order'] as List<dynamic>?) ?? <dynamic>[]).cast<int>();
    if (order.length != _questions.length) return false;
    _order = order;
    _pos = ((state['pos'] as int?) ?? 0).clamp(0, order.length - 1).toInt();
    _examAnswers
      ..clear()
      ..addAll(((state['ans'] as Map<String, dynamic>?) ??
              <String, dynamic>{})
          .map((String k, dynamic v) =>
              MapEntry<int, int>(int.parse(k), v as int)));
    _remaining = (state['left'] as int?) ?? _examSeconds;
    if (_remaining <= 0) _remaining = _examSeconds;
    _submitted = false;
    return true;
  }

  void _rememberActivity() {
    if (widget.onlyIndices != null) return;
    widget.progress.saveLastActivity(
      widget.day.day,
      _mode == QuizMode.exam ? 'exam' : 'practice',
      _pos,
    );
  }

  /// Move to a position and persist it, so leaving and reopening
  /// lands exactly here.
  void _setPos(int pos) {
    setState(() => _pos = pos.clamp(0, _order.length - 1).toInt());
    if (widget.onlyIndices != null) return;
    if (_mode == QuizMode.practice) {
      widget.progress.savePracticePos(widget.day.day, _qi);
    } else {
      _saveExam();
    }
    _rememberActivity();
  }

  void _saveExam() {
    if (widget.onlyIndices != null || _submitted) return;
    widget.progress.saveExamState(
      widget.day.day,
      order: List<int>.of(_order),
      pos: _pos,
      answers: Map<int, int>.of(_examAnswers),
      remaining: _remaining,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _autoAdvance?.cancel();
    // Persist the exact leaving point for resume.
    if (widget.onlyIndices == null && !_submitted) {
      if (_mode == QuizMode.practice) {
        widget.progress.savePracticePos(widget.day.day, _qi);
      } else {
        _saveExam();
      }
      _rememberActivity();
    }
    super.dispose();
  }

  /// Exam: 45 seconds per question (20 questions = 15 minutes),
  /// counting down; auto-submits when it reaches zero.
  int get _examSeconds => _order.length * 45;

  void _setMode(QuizMode mode) {
    _timer?.cancel();
    _autoAdvance?.cancel();
    if (mode == QuizMode.exam) {
      // An interrupted exam resumes; a fresh one starts blank and
      // shuffled (practice answers never carry over).
      final bool restored = _examAnswers.isEmpty && _restoreExam();
      setState(() {
        _mode = mode;
        _elapsed = 0;
        if (!restored && _examAnswers.isEmpty) {
          _remaining = _examSeconds;
          _pos = 0;
          _order = List<int>.of(_order)..shuffle();
        }
      });
      _startExamTimer();
    } else {
      setState(() {
        _mode = mode;
        _elapsed = 0;
        _remaining = _examSeconds;
        _order.sort();
        _pos = widget.onlyIndices == null ? _resumePos() : 0;
      });
    }
    _rememberActivity();
  }

  void _startExamTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _submitted) {
        return;
      }
      setState(() {
        _elapsed++;
        _remaining--;
      });
      if (_remaining <= 0) {
        _submit();
      } else if (_elapsed % 5 == 0) {
        _saveExam();
      }
    });
  }

  String get _timeText {
    final int left = _remaining < 0 ? 0 : _remaining;
    final String m = (left ~/ 60).toString().padLeft(2, '0');
    final String s = (left % 60).toString().padLeft(2, '0');
    return bn('$m:$s');
  }

  int get _streak {
    int streak = 0;
    for (int i = _qi; i >= 0; i--) {
      if (_answers[i] == _questions[i].answer) {
        streak++;
      } else if (_answers.containsKey(i)) {
        break;
      }
    }
    return streak;
  }

  Future<void> _choose(int option) async {
    final bool already = _answers.containsKey(_qi);
    HapticFeedback.selectionClick();
    setState(() => _answers[_qi] = option);
    if (_mode == QuizMode.practice && _srRecorded.add(_qi)) {
      // Spaced repetition: wrong answers return in 1/3/7 days.
      widget.progress.recordReview(
        widget.day.day,
        _qi,
        option == _question.answer,
      );
    }
    widget.progress.recordActiveDay();
    if (_mode == QuizMode.practice) {
      await widget.progress
          .saveAnswers(widget.day.day, _practiceAnswers, _flags);
      if (widget.onlyIndices == null) {
        await widget.progress.savePracticePos(widget.day.day, _qi);
      }
    } else {
      _saveExam();
    }
    _rememberActivity();
    if (_mode == QuizMode.practice) {
      _showExplanation(option);
    }
    if (_mode == QuizMode.practice && !already) {
      if (option == _question.answer) {
        HapticFeedback.lightImpact();
        _autoAdvance?.cancel();
        // With a topic lesson to read, stay on this question so the
        // "টপিকটা শিখো" button can be tapped; user presses পরের.
        if (_question.lesson != null) {
          return;
        }
        _autoAdvance = Timer(const Duration(milliseconds: 1400), () {
          if (mounted && _pos < _order.length - 1) {
            _setPos(_pos + 1);
          }
        });
      } else {
        HapticFeedback.heavyImpact();
      }
    }
  }


  void _showExplanation(int chosen) {
    final Question q = _question;
    final bool correct = chosen == q.answer;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext ctx) => Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  correct ? Icons.check_circle : Icons.cancel,
                  color: correct
                      ? const Color(0xFF0B6E2F)
                      : const Color(0xFFB00020),
                  size: 30,
                ),
                const SizedBox(width: 10),
                Text(
                  correct
                      ? 'ঠিক হয়েছে!'
                      : 'ভুল — সঠিক উত্তর ${_keys[q.answer]}',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: correct
                        ? const Color(0xFF0B6E2F)
                        : const Color(0xFFB00020),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Flexible(
              child: SingleChildScrollView(
                child: Text(
                  q.explanation,
                  style: const TextStyle(
                    fontFamily: 'SolaimanLipi',
                    fontSize: 18,
                    height: 1.55,
                    fontWeight: FontWeight.w600,
                    color: ink,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                if (q.lesson != null)
                  Expanded(
                    child: PillButton(
                      label: 'টপিকটা শিখো 📖',
                      fontSize: 16,
                      verticalPadding: 11,
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (BuildContext context) =>
                                LessonScreen(
                                  question: q,
                                  day: widget.day,
                                  progress: widget.progress,
                                ),
                          ),
                        );
                      },
                    ),
                  ),
                if (q.lesson != null) const SizedBox(width: 12),
                Expanded(
                  child: PillButton(
                    label: _pos < _order.length - 1 ? 'পরের প্রশ্ন →' : 'বন্ধ করো',
                    fontSize: 16,
                    verticalPadding: 11,
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      if (_pos < _order.length - 1) {
                        _setPos(_pos + 1);
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }


  /// Reset this day's answers so the user can test themselves again
  /// from scratch (practice and exam both start blank).
  Future<void> _resetAnswers() async {
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('আবার শুরু করবে?'),
        content: const Text(
            'এই দিনের সব উত্তর মুছে যাবে, নিজেকে আবার যাচাই করতে পারবে।'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('না'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('হ্যাঁ, আবার শুরু'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    await widget.progress.resetDay(widget.day.day);
    if (!mounted) return;
    setState(() {
      _practiceAnswers.clear();
      _examAnswers.clear();
      _flags.clear();
      _pos = 0;
      _submitted = false;
      _elapsed = 0;
      _remaining = _examSeconds;
    });
  }

  Future<void> _toggleFlag() async {
    setState(() {
      if (_flags.contains(_qi)) {
        _flags.remove(_qi);
      } else {
        _flags.add(_qi);
      }
    });
    widget.progress.recordActiveDay();
    if (_mode == QuizMode.practice) {
      await widget.progress
          .saveAnswers(widget.day.day, _practiceAnswers, _flags);
      if (widget.onlyIndices == null) {
        await widget.progress.savePracticePos(widget.day.day, _qi);
      }
    } else {
      _saveExam();
    }
    _rememberActivity();
  }

  void _submit() {
    if (_submitted) {
      return;
    }
    _submitted = true;
    _timer?.cancel();
    _autoAdvance?.cancel();
    final int score = _order
        .where((int i) => _answers[i] == _questions[i].answer)
        .length;
    if (widget.onlyIndices == null) {
      widget.progress.saveBest(widget.day.day, score);
      widget.progress.clearExamState(widget.day.day);
      if (_mode == QuizMode.exam) {
        final int wrong = _order
            .where((int i) =>
                _answers.containsKey(i) &&
                _answers[i] != _questions[i].answer)
            .length;
        widget.progress.recordExamResult(
          widget.day.day,
          correct: score,
          wrong: wrong,
          total: _order.length,
        );
      }
    }
    if (_mode == QuizMode.exam) {
      for (final int i in _order) {
        if (_answers.containsKey(i) && _srRecorded.add(i)) {
          widget.progress
              .recordReview(widget.day.day, i, _answers[i] == _questions[i].answer);
        }
      }
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => ResultScreen(
          day: widget.day,
          progress: widget.progress,
          answers: Map<int, int>.of(_answers),
          indices: List<int>.of(_order),
          elapsedSeconds: _mode == QuizMode.exam ? _elapsed : null,
          examMode: _mode == QuizMode.exam,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Question q = _question;
    final int? chosen = _answers[_qi];
    final bool revealed = _mode == QuizMode.practice && chosen != null;
    return Scaffold(
      body: RainbowBackground(
        kind: bgForSubject(q.subject),
        texture: subjectGlyph(q.subject),
        textureAlignment: Alignment.bottomLeft,
        child: SafeArea(
          child: GestureDetector(
            onHorizontalDragEnd: (DragEndDetails details) {
              final double v = details.primaryVelocity ?? 0;
              if (v < -250 && _pos < _order.length - 1) {
                _setPos(_pos + 1);
              } else if (v > 250 && _pos > 0) {
                _setPos(_pos - 1);
              }
            },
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
                        'দিন ${bn(widget.day.day)}',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: ink,
                          shadows: floatShadow,
                        ),
                      ),
                      const Spacer(),
                      _ModeSwitch(mode: _mode, onChanged: _setMode),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      Text(
                        q.subject,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: subjectColor(q.subject),
                          shadows: floatShadow,
                        ),
                      ),
                      if (q.previousYear != null) ...<Widget>[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '★ ${q.previousYear}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: ink,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 12),
                      Text(
                        '${bn(_pos + 1)}/${bn(_order.length)}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          shadows: floatShadow,
                        ),
                      ),
                      const Spacer(),
                      if (_mode == QuizMode.practice && _streak >= 2)
                        Text(
                          '🔥 ${bn(_streak)} টানা ঠিক',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFFFE600),
                            shadows: floatShadow,
                          ),
                        ),
                      if (_mode == QuizMode.exam)
                        Text(
                          '⏱ $_timeText',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: _remaining < 60
                                ? const Color(0xFFFF3B30)
                                : Colors.white,
                            shadows: floatShadow,
                          ),
                        ),
                      TextButton(
                        onPressed: _resetAnswers,
                        child: const Text(
                          '↺ আবার শুরু',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            shadows: floatShadow,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _toggleFlag,
                        child: Text(
                          _flags.contains(_qi) ? '⚑ রেখেছ' : '⚑ পরে',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: _flags.contains(_qi)
                                ? const Color(0xFFFF9500)
                                : Colors.white,
                            shadows: floatShadow,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // No scrolling: question and explanation shrink to
                  // fit (FittedBox) so one screen always holds all.
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Text(
                        q.text,
                        key: ValueKey<int>(_qi),
                        style: const TextStyle(
                          fontSize: 26,
                          height: 1.3,
                          fontWeight: FontWeight.w900,
                          color: ink,
                          shadows: floatShadow,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  // Options start right below the question.
                  Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          for (int i = 0; i < q.options.length; i++) ...<Widget>[
                            if (i > 0) const SizedBox(height: 12),
                            _OptionRow(
                              letter: _keys[i],
                              letterColor: _keyColors[i],
                              text: q.options[i],
                              state: _optionState(i, chosen, revealed),
                              onTap: () => _choose(i),
                            ),
                          ],
                        ],
                  ),
                  const Spacer(),
                  SizedBox(
                    height: 44,
                    child: _mode == QuizMode.exam
                        ? Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'পরীক্ষা চলছে — উত্তর শেষে ফলাফল, '
                              'ভুল উত্তরে -${bn('0.25')}',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                shadows: floatShadow,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      _NavText(
                        label: '← আগের',
                        enabled: _pos > 0,
                        onTap: () => _setPos(_pos - 1),
                      ),
                      Expanded(
                        child: _Dots(
                          total: _order.length,
                          current: _pos,
                          answered: _order
                              .map((int i) => _answers.containsKey(i))
                              .toList(),
                          onTap: _setPos,
                        ),
                      ),
                      if (_pos < _order.length - 1)
                        _NavText(
                          label: 'পরের →',
                          enabled: true,
                          onTap: () => _setPos(_pos + 1),
                        )
                      else
                        _NavText(
                          label: 'জমা দাও ✓',
                          enabled: true,
                          onTap: _submit,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  _OptionState _optionState(int i, int? chosen, bool revealed) {
    if (!revealed) {
      return chosen == i ? _OptionState.selected : _OptionState.idle;
    }
    if (i == _question.answer) {
      return _OptionState.correct;
    }
    if (i == chosen) {
      return _OptionState.wrong;
    }
    return _OptionState.idle;
  }
}

enum _OptionState { idle, selected, correct, wrong }

class _OptionRow extends StatefulWidget {
  const _OptionRow({
    required this.letter,
    required this.letterColor,
    required this.text,
    required this.state,
    required this.onTap,
  });

  final String letter;
  final Color letterColor;
  final String text;
  final _OptionState state;
  final VoidCallback onTap;

  @override
  State<_OptionRow> createState() => _OptionRowState();
}

class _OptionRowState extends State<_OptionRow> {
  bool _pressed = false;

  String get letter => widget.letter;
  Color get letterColor => widget.letterColor;
  String get text => widget.text;
  _OptionState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    Color textColor = ink;
    Color wash = Colors.white.withValues(alpha: 0.20);
    Color border = Colors.white.withValues(alpha: 0.55);
    if (state == _OptionState.correct) {
      textColor = const Color(0xFF0B6E2F);
      wash = const Color(0xFF34C759).withValues(alpha: 0.35);
      border = const Color(0xFF0B6E2F);
    } else if (state == _OptionState.wrong) {
      textColor = const Color(0xFFB00020);
      wash = const Color(0xFFFF3B30).withValues(alpha: 0.30);
      border = const Color(0xFFB00020);
    } else if (state == _OptionState.selected) {
      wash = Colors.white.withValues(alpha: 0.60);
      border = Colors.white;
    }
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _pressed ? 4 : 0, 0)
          ..scaleByDouble(_pressed ? 0.97 : 1.0, _pressed ? 0.97 : 1.0, 1, 1),
        transformAlignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 16),
        decoration: BoxDecoration(
          color: wash,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border, width: 1.6),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: letterColor.withValues(alpha: 0.22),
              ),
              child: Text(
                letter,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: letterColor,
                  shadows: floatShadow,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                  shadows: floatShadow,
                ),
              ),
            ),
            if (state == _OptionState.selected ||
                state == _OptionState.correct)
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.4, end: 1),
                duration: const Duration(milliseconds: 220),
                curve: Curves.elasticOut,
                builder: (BuildContext context, double scale, Widget? child) =>
                    Transform.scale(scale: scale, child: child),
                child: Icon(Icons.check_circle,
                  color: state == _OptionState.correct
                      ? const Color(0xFF0B6E2F)
                      : letterColor,
                  size: 30),
              ),
            if (state == _OptionState.wrong)
              const Icon(Icons.cancel,
                  color: Color(0xFFB00020), size: 30),
          ],
        ),
      ),
    );
  }
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.mode, required this.onChanged});

  final QuizMode mode;
  final ValueChanged<QuizMode> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget segment(String label, QuizMode value) {
      final bool active = mode == value;
      return GestureDetector(
        onTap: () => onChanged(value),
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: active
                ? Colors.white.withValues(alpha: 0.85)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: active ? ink : Colors.white,
              shadows: floatShadow,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: ink.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          segment('অনুশীলন', QuizMode.practice),
          segment('পরীক্ষা', QuizMode.exam),
        ],
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({
    required this.total,
    required this.current,
    required this.answered,
    required this.onTap,
  });

  final int total;
  final int current;
  final List<bool> answered;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    // One line between prev/next, fading transparent to both sides.
    final int start = (current - 4).clamp(0, total > 9 ? total - 9 : 0);
    final int end = (start + 9).clamp(0, total);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        for (int i = start; i < end; i++)
          GestureDetector(
            onTap: () => onTap(i),
            child: Opacity(
              opacity: 1 - (i - current).abs() * 0.16,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == current ? 20 : 9,
                height: 9,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: i == current
                      ? const Color(0xFFFFE600)
                      : answered[i]
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.4),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _NavText extends StatelessWidget {
  const _NavText({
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
