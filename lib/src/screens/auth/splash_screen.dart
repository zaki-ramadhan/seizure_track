import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    this.isReadyToContinue = false,
    this.continueLabel = 'Lanjutkan',
    this.onContinue,
    this.errorMessage,
    this.onRetry,
    super.key,
  });

  static const routeName = '/splash';
  static const _logoAssetPath = 'assets/img/starter img.png';

  final bool isReadyToContinue;
  final String continueLabel;
  final VoidCallback? onContinue;
  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 980),
  );
  late final Animation<double> _screenOpacity = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOutCubic,
  );
  late final Animation<double> _logoOpacity = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.08, 0.52, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _logoScale = Tween<double>(begin: 0.9, end: 1)
      .animate(
        CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.08, 0.72, curve: Curves.easeOutCubic),
        ),
      );
  late final Animation<double> _titleOpacity = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.22, 0.8, curve: Curves.easeOutCubic),
  );
  late final Animation<Offset> _titleOffset =
      Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(
        CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.22, 0.82, curve: Curves.easeOutCubic),
        ),
      );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      precacheImage(const AssetImage(SplashScreen._logoAssetPath), context);
      _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF9FD2FF), Color(0xFFE3F1FF), Colors.white],
            stops: [0, 0.32, 1],
          ),
        ),
        child: SafeArea(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Opacity(
                opacity: _screenOpacity.value,
                child: _SplashContent(
                  theme: theme,
                  logoOpacity: _logoOpacity,
                  logoScale: _logoScale,
                  titleOpacity: _titleOpacity,
                  titleOffset: _titleOffset,
                  isReadyToContinue: widget.isReadyToContinue,
                  continueLabel: widget.continueLabel,
                  onContinue: widget.onContinue,
                  errorMessage: widget.errorMessage,
                  onRetry: widget.onRetry,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SplashContent extends StatelessWidget {
  const _SplashContent({
    required this.theme,
    required this.logoOpacity,
    required this.logoScale,
    required this.titleOpacity,
    required this.titleOffset,
    required this.isReadyToContinue,
    required this.continueLabel,
    required this.onContinue,
    required this.errorMessage,
    required this.onRetry,
  });

  final ThemeData theme;
  final Animation<double> logoOpacity;
  final Animation<double> logoScale;
  final Animation<double> titleOpacity;
  final Animation<Offset> titleOffset;
  final bool isReadyToContinue;
  final String continueLabel;
  final VoidCallback? onContinue;
  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 36, 28, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FadeTransition(
            opacity: titleOpacity,
            child: Text(
              'SEIZURE-TRACK',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 18),
          FadeTransition(
            opacity: titleOpacity,
            child: SlideTransition(
              position: titleOffset,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Seizure-Track\nmembantu orang tua memulai dengan lebih tenang.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w800,
                      height: 1.18,
                      letterSpacing: -0.9,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Dibuat oleh: Imelda Mawarni',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Dosen Pembimbing 1:\nNs. Nanang Saprudin, S.Kep., M.Kep.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Dosen Pembimbing 2:\nNs Neneng Aria Nengsih, S.Kep., M.Kep.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          Center(
            child: FadeTransition(
              opacity: logoOpacity,
              child: ScaleTransition(
                scale: logoScale,
                child: SizedBox(
                  width: 174,
                  height: 174,
                  child: Image.asset(
                    SplashScreen._logoAssetPath,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
          const Spacer(),
          FadeTransition(
            opacity: titleOpacity,
            child: Text(
              'Pemantauan kejang anak, panduan cepat, dan pengingat penting untuk keluarga dalam satu aplikasi.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: errorMessage != null
                ? Column(
                    key: const ValueKey('error'),
                    children: [
                      Text(
                        errorMessage!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w600,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: onRetry,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          child: Text(
                            'Coba Lagi',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : isReadyToContinue
                ? SizedBox(
                    key: const ValueKey('continue'),
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: onContinue,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      child: Text(
                        continueLabel,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                : Column(
                    key: const ValueKey('loading'),
                    children: [
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.6,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Tunggu sebentar...',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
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
