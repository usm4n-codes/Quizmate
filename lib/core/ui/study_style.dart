import 'package:flutter/material.dart';

abstract final class StudyStyle {
  static const ink = Color(0xff23382f);
  static const muted = Color(0xff6b776e);
  static const green = Color(0xff28634c);
  static const canvas = Color(0xfff8f9f5);
  static const line = Color(0xffe6eae2);
  static const mint = Color(0xffedf3e8);

  static ThemeData theme() {
    final base = ThemeData(useMaterial3: true, fontFamily: 'Roboto');
    return base.copyWith(
      scaffoldBackgroundColor: canvas,
      colorScheme: ColorScheme.fromSeed(
        seedColor: green,
        primary: green,
        surface: Colors.white,
      ),
      textTheme: base.textTheme
          .apply(fontFamily: 'Roboto', bodyColor: ink, displayColor: ink)
          .copyWith(
            headlineLarge: const TextStyle(
              fontFamily: 'Roboto',
              fontSize: 36,
              height: 1.12,
              fontWeight: FontWeight.w700,
              letterSpacing: -1.4,
              color: ink,
            ),
            headlineMedium: const TextStyle(
              fontFamily: 'Roboto',
              fontSize: 29,
              height: 1.2,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.8,
              color: ink,
            ),
            titleLarge: const TextStyle(
              fontFamily: 'Roboto',
              fontSize: 21,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
              color: ink,
            ),
            bodyLarge: const TextStyle(
              fontFamily: 'Roboto',
              fontSize: 16,
              height: 1.55,
              color: ink,
            ),
            bodyMedium: const TextStyle(
              fontFamily: 'Roboto',
              fontSize: 14,
              height: 1.5,
              color: ink,
            ),
          ),
      appBarTheme: const AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: line),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: green,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 54),
          textStyle: const TextStyle(
            fontFamily: 'Roboto',
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          minimumSize: const Size(48, 54),
          side: const BorderSide(color: line),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: canvas,
        contentPadding: const EdgeInsets.all(18),
        labelStyle: const TextStyle(fontFamily: 'Roboto', color: muted),
        hintStyle: const TextStyle(fontFamily: 'Roboto', color: muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: green, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(color: line),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: green,
        linearTrackColor: line,
      ),
    );
  }
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: const TextStyle(
      fontFamily: 'Roboto',
      fontSize: 10,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.8,
      color: StudyStyle.muted,
    ),
  );
}

class StudyIcon extends StatelessWidget {
  const StudyIcon(
    this.icon, {
    super.key,
    this.color = StudyStyle.green,
    this.background = StudyStyle.mint,
    this.size = 48,
  });
  final IconData icon;
  final Color color, background;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(size * .3),
    ),
    child: Icon(icon, color: color, size: size * .48),
  );
}

class StatusPill extends StatelessWidget {
  const StatusPill(
    this.label, {
    super.key,
    this.color = StudyStyle.green,
    this.background = StudyStyle.mint,
  });
  final String label;
  final Color color, background;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontFamily: 'Roboto',
        color: color,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class StudyEmpty extends StatelessWidget {
  const StudyEmpty({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title, message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
    child: Column(
      children: [
        StudyIcon(icon, size: 56),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Roboto',
            color: StudyStyle.muted,
            height: 1.6,
          ),
        ),
      ],
    ),
  );
}

class NoteArtwork extends StatelessWidget {
  const NoteArtwork({super.key});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 102,
    height: 118,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Transform.rotate(
          angle: -.16,
          child: Container(
            width: 77,
            height: 99,
            decoration: BoxDecoration(
              color: const Color(0xffc9d9b9),
              borderRadius: BorderRadius.circular(13),
            ),
          ),
        ),
        Transform.rotate(
          angle: .12,
          child: Container(
            width: 77,
            height: 99,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0f23382f),
                  blurRadius: 15,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  color: StudyStyle.green,
                  size: 21,
                ),
                const Spacer(),
                for (final width in [42.0, 32.0, 38.0])
                  Container(
                    width: width,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 7),
                    decoration: BoxDecoration(
                      color: StudyStyle.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const Positioned(
          right: 0,
          bottom: 4,
          child: StudyIcon(
            Icons.check_rounded,
            size: 32,
            background: StudyStyle.green,
            color: Colors.white,
          ),
        ),
      ],
    ),
  );
}
