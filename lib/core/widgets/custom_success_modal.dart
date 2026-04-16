import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/theme.dart';

/// A beautiful, animated success modal for global use across the app.
///
/// Usage:
/// ```dart
/// await CustomSuccessModal.show(
///   context,
///   title: 'Yeay, Berhasil! 🎉',
///   message: 'Data kamu sudah tersimpan dengan aman.',
/// );
/// ```
class CustomSuccessModal {
  static Future<void> show(
    BuildContext context, {
    required String title,
    required String message,
    String buttonText = 'OK, Siap!',
    VoidCallback? onClosed,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _SuccessDialog(
        title: title,
        message: message,
        buttonText: buttonText,
        onClosed: onClosed,
      ),
    );
  }
}

class _SuccessDialog extends StatefulWidget {
  final String title;
  final String message;
  final String buttonText;
  final VoidCallback? onClosed;

  const _SuccessDialog({
    required this.title,
    required this.message,
    required this.buttonText,
    this.onClosed,
  });

  @override
  State<_SuccessDialog> createState() => _SuccessDialogState();
}

class _SuccessDialogState extends State<_SuccessDialog>
    with TickerProviderStateMixin {
  late final AnimationController _entryController;
  late final AnimationController _checkController;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _fadeAnim;
  late final Animation<double> _checkDraw;

  @override
  void initState() {
    super.initState();

    // Entry animation: scale + fade
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _scaleAnim = CurvedAnimation(
        parent: _entryController, curve: Curves.easeOutBack);
    _fadeAnim = CurvedAnimation(
        parent: _entryController, curve: Curves.easeIn);

    // Checkmark draw animation
    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _checkDraw = CurvedAnimation(
        parent: _checkController, curve: Curves.easeOutCubic);

    _entryController.forward().then((_) => _checkController.forward());
  }

  @override
  void dispose() {
    _entryController.dispose();
    _checkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnim,
      child: ScaleTransition(
        scale: _scaleAnim,
        child: Dialog(
          elevation: 6,
          shadowColor: Colors.black26,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 36, 28, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Animated Checkmark Icon
                SizedBox(
                  width: 88,
                  height: 88,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Soft green background circle
                      Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF1B5E20).withValues(alpha: 0.1),
                        ),
                      ),
                      // Outer ring
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppTheme.primaryColor,
                            width: 2.5,
                          ),
                        ),
                      ),
                      // Animated checkmark
                      AnimatedBuilder(
                        animation: _checkDraw,
                        builder: (_, _) => CustomPaint(
                          size: const Size(40, 40),
                          painter: _CheckmarkPainter(
                            progress: _checkDraw.value,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Title
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 10),

                // Message
                Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: Colors.black54,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),

                // CTA Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onClosed?.call();
                    },
                    child: Text(
                      widget.buttonText,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A CustomPainter that draws an animated checkmark based on [progress] (0.0 → 1.0).
class _CheckmarkPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _CheckmarkPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Checkmark path: two segments
    // Segment 1: from left-bottom corner to mid-bottom
    // Segment 2: from mid-bottom to top-right
    final p1 = Offset(size.width * 0.15, size.height * 0.52);
    final p2 = Offset(size.width * 0.42, size.height * 0.75);
    final p3 = Offset(size.width * 0.85, size.height * 0.28);

    final totalLength = _dist(p1, p2) + _dist(p2, p3);
    final drawn = totalLength * progress;

    final path = Path();
    path.moveTo(p1.dx, p1.dy);

    final seg1Len = _dist(p1, p2);
    if (drawn <= seg1Len) {
      final t = drawn / seg1Len;
      path.lineTo(
        p1.dx + (p2.dx - p1.dx) * t,
        p1.dy + (p2.dy - p1.dy) * t,
      );
    } else {
      path.lineTo(p2.dx, p2.dy);
      final remaining = drawn - seg1Len;
      final seg2Len = _dist(p2, p3);
      final t = min(remaining / seg2Len, 1.0);
      path.lineTo(
        p2.dx + (p3.dx - p2.dx) * t,
        p2.dy + (p3.dy - p2.dy) * t,
      );
    }

    canvas.drawPath(path, paint);
  }

  double _dist(Offset a, Offset b) {
    final dx = b.dx - a.dx;
    final dy = b.dy - a.dy;
    return sqrt(dx * dx + dy * dy);
  }

  @override
  bool shouldRepaint(_CheckmarkPainter old) => old.progress != progress;
}
