import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data_service.dart';
import 'home_screen.dart';
import 'models.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Edge-to-edge: the rainbow background runs under a transparent
  // status bar; a gradient scrim (see BwdbApp) keeps icons readable.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final DataService data = DataService(prefs);
  final List<DayData> local = await data.loadLocal();
  final ValueNotifier<List<DayData>> days =
      ValueNotifier<List<DayData>>(local);
  runApp(
    BwdbApp(
      days: days,
      progress: ProgressStore(prefs),
    ),
  );
  // Silent online refresh: new days arrive without reinstall or update,
  // then stay cached for offline use. Failure changes nothing.
  unawaited(
    data.refresh().then((List<DayData>? merged) {
      if (merged != null && merged.length >= days.value.length) {
        days.value = merged;
      }
    }),
  );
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
      builder: (BuildContext context, Widget? child) {
        // Status-bar scrim on every screen, splash included: solid deep
        // indigo at the very top, fading gradually to fully transparent
        // below the status bar, blending into the rainbow background.
        // White status icons stay readable on the solid top.
        final double topInset = MediaQuery.paddingOf(context).top;
        return Stack(
          children: <Widget>[
            if (child != null) child,
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: topInset + 72,
              child: const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        ink,
                        Color(0xCC1E1B4B),
                        Color(0x661E1B4B),
                        Color(0x001E1B4B),
                      ],
                      stops: <double>[0, 0.35, 0.7, 1],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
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
          Image.asset('assets/splash.png', fit: BoxFit.cover),
          Positioned(
            left: 34,
            bottom: 64,
            width: 280,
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
                        left: 280 * p,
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
