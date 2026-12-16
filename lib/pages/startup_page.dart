import 'package:flutter/material.dart';

import '../widgets/projek_ui.dart';

class StartupPage extends StatefulWidget {
  const StartupPage({super.key, required this.initialize, required this.child});

  final Future<void> Function() initialize;
  final Widget child;

  @override
  State<StartupPage> createState() => _StartupPageState();
}

class _StartupPageState extends State<StartupPage> {
  late final Future<void> _initialize;
  bool _animasiSelesai = false;

  @override
  void initState() {
    super.initState();
    _initialize = Future<void>.sync(widget.initialize);
  }

  @override
  Widget build(BuildContext context) {
    final kurangiGerakan = MediaQuery.disableAnimationsOf(context);
    return FutureBuilder<void>(
      future: _initialize,
      builder: (context, snapshot) {
        final siap = snapshot.connectionState == ConnectionState.done;
        return AnimatedSwitcher(
          duration: kurangiGerakan
              ? Duration.zero
              : const Duration(milliseconds: 240),
          child: siap && (kurangiGerakan || _animasiSelesai)
              ? (snapshot.hasError
                    ? Scaffold(
                        body: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'Gagal memulai SkillMatch: ${snapshot.error}',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      )
                    : widget.child)
              : _SplashSkillMatch(
                  kurangiGerakan: kurangiGerakan,
                  onEnd: () {
                    if (mounted) setState(() => _animasiSelesai = true);
                  },
                ),
        );
      },
    );
  }
}

class _SplashSkillMatch extends StatelessWidget {
  const _SplashSkillMatch({required this.kurangiGerakan, required this.onEnd});

  final bool kurangiGerakan;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final logo = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/logo.png',
          width: 104,
          height: 104,
          excludeFromSemantics: true,
        ),
        const SizedBox(height: 14),
        const Text(
          'SkillMatch',
          style: TextStyle(
            color: projekTeks,
            fontSize: 28,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
    final konten = kurangiGerakan
        ? logo
        : TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1050),
            curve: Curves.easeOutCubic,
            onEnd: onEnd,
            child: logo,
            builder: (context, value, child) => Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 12 * (1 - value)),
                child: Transform.scale(scale: .78 + .22 * value, child: child),
              ),
            ),
          );
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF8FAFF), Color(0xFFEAF3FE), Color(0xFFEAFBF5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(child: Center(child: konten)),
      ),
    );
  }
}
