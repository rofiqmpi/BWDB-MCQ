import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data_service.dart';
import 'firebase_sync.dart';
import 'home_screen.dart';
import 'models.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Edge-to-edge: the rainbow background runs under a transparent
  // status bar; a gradient scrim (see BwdbApp) keeps icons readable.
  await SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.manual,
    overlays: SystemUiOverlay.values,
  );
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final DataService data = DataService(prefs);
  final List<DayData> local = await data.loadLocal();
  final ValueNotifier<List<DayData>> days =
      ValueNotifier<List<DayData>>(local);
  final ProgressStore progress = ProgressStore(prefs);
  runApp(
    BwdbApp(
      days: days,
      progress: progress,
    ),
  );
  // Background sign-in: silent anonymous ID per user, progress
  // preserved in the cloud under that ID.
  final FirebaseSync sync = FirebaseSync(prefs);
  progress.onWrite = sync.pushDay;
  unawaited(sync.init());
  // Silent online refresh: new days arrive without reinstall or update,
  // then stay cached for offline use. Failure changes nothing.
  Future<void> refreshDays() async {
    List<DayData>? merged = await data.refresh();
    if (merged == null) {
      // One quiet retry: a transient network/CDN hiccup must not
      // leave the home button on yesterday's day.
      await Future<void>.delayed(const Duration(seconds: 5));
      merged = await data.refresh();
    }
    if (merged != null && merged.length >= days.value.length) {
      days.value = merged;
    }
  }

  unawaited(refreshDays());
}

class BwdbApp extends StatelessWidget {
  const BwdbApp({
    super.key,
    required this.days,
    required this.progress,
  });

  final ValueNotifier<List<DayData>> days;
  final ProgressStore progress;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BWDB MCQ',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: ink),
        fontFamily: 'Roboto',
      ),
      home: SplashScreen(days: days, progress: progress),
    );
  }
}

/// The exact approved splash image, full screen, then home.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.days,
    required this.progress,
  });

  final ValueNotifier<List<DayData>> days;
  final ProgressStore progress;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _load;
  @override
  void initState() {
    super.initState();
    _load = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward();
    Timer(const Duration(milliseconds: 1700), () {
      if (!mounted) {
        return;
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (BuildContext context) => HomeScreen(
            days: widget.days,
            progress: widget.progress,
          ),
        ),
      );
    });
  }

  @override
  void dispose() {
    _load.dispose();
    super.dispose();
  }

  static String _bn(int n) {
    const String d = '০১২৩৪৫৬৭৮৯';
    return n.toString().split('').map((String c) => d[int.parse(c)]).join();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          // Splash built from widgets (not a stretched image), so it
          // sits correctly on every screen size.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  Color(0xFFFF6B57),
                  Color(0xFFFF9500),
                  Color(0xFFFFCC00),
                  Color(0xFF34C759),
                  Color(0xFF00C7BE),
                  Color(0xFF007AFF),
                  Color(0xFFAF52DE),
                ],
              ),
            ),
          ),
          const Positioned.fill(
            child: ColoredBox(color: Color(0x4DFFFFFF)),
          ),
          Positioned(
            top: -40,
            right: -30,
            child: IgnorePointer(
              child: Transform.rotate(
                angle: -0.18,
                child: Text(
                  '?',
                  style: TextStyle(
                    fontSize: 430,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 34,
            right: 34,
            bottom: 150,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 118,
                  height: 118,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: Colors.white, width: 4),
                    image: const DecorationImage(
                      image: AssetImage('assets/logo.png'),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'BWDB',
                  style: TextStyle(
                    fontSize: 54,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1E1B4B),
                  ),
                ),
                const Text(
                  'MCQ',
                  style: TextStyle(
                    fontSize: 54,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'অফিস সহায়ক পরীক্ষা',
                  style: TextStyle(
                    fontFamily: 'SolaimanLipi',
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 34,
            right: 34,
            bottom: 64,
            child: AnimatedBuilder(
              animation: _load,
              builder: (BuildContext context, Widget? child) {
                final double p = Curves.easeOut.transform(_load.value);
                final int pc = (p * 100).round();
                return SizedBox(
                  height: 56,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      Positioned(
                        left: (MediaQuery.sizeOf(context).width - 68) * p,
                        bottom: 24,
                        child: FractionalTranslation(
                          translation: const Offset(-0.5, 0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1E1B4B),
                                  borderRadius: BorderRadius.circular(9),
                                  boxShadow: const <BoxShadow>[
                                    BoxShadow(
                                      color: Color(0x731E1B4B),
                                      blurRadius: 18,
                                      offset: Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  '${_bn(pc)}%',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              CustomPaint(
                                size: const Size(12, 6),
                                painter: _BoardTailPainter(),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          height: 10,
                          decoration: BoxDecoration(
                            color: const Color(0x66FFFFFF),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: p,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                gradient: const LinearGradient(
                                  colors: <Color>[
                                    Color(0xFFFF3B30),
                                    Color(0xFFFF9500),
                                    Color(0xFFFFCC00),
                                    Color(0xFF34C759),
                                    Color(0xFF00C7BE),
                                    Color(0xFF007AFF),
                                    Color(0xFFAF52DE),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}


class _BoardTailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = const Color(0xFF1E1B4B);
    final Path path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
