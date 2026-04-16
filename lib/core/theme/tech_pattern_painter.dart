import 'package:flutter/material.dart';

class TechPatternPainter extends CustomPainter {
  final Color color;
  final double density;

  TechPatternPainter({
    required this.color,
    this.density = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // A simple grid/circuit pattern optimized for best practices.
    // Instead of drawing random slow paths, we draw a deterministic hex/grid pattern 
    // that looks like a PCB or digital circuit trace but keeps the UI clean.

    final double gridSpacing = 40.0 / density;
    
    // We only cover the top portion of the screen gently, or sparsely across.
    // Making it very subtle.
    for (double y = gridSpacing / 2; y < size.height; y += gridSpacing) {
      for (double x = gridSpacing / 2; x < size.width; x += gridSpacing) {
        
        // Pseudo-random but deterministic logic based on coordinates
        int val = (x * y).round();
        
        if (val % 3 == 0) {
          // Draw a connecting horizontal line
          if (x + gridSpacing < size.width && val % 5 != 0) {
            canvas.drawLine(
              Offset(x, y), 
              Offset(x + gridSpacing, y), 
              paint
            );
          }
          
          // Draw a vertical connecting line
          if (y + gridSpacing < size.height && val % 7 != 0) {
            canvas.drawLine(
              Offset(x, y), 
              Offset(x, y + gridSpacing), 
              paint
            );
          }
          
          // Add a "node" (dot) on certain intersections
          if (val % 2 == 0) {
             canvas.drawCircle(Offset(x, y), 2.5, dotPaint);
          }
        } else if (val % 5 == 0) {
          // Add small diagonal lines like PCB traces
          canvas.drawLine(
            Offset(x, y),
            Offset(x + gridSpacing/2, y + gridSpacing/2),
            paint
          );
        }
        
      }
    }
  }

  @override
  bool shouldRepaint(covariant TechPatternPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.density != density;
  }
}
