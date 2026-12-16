import 'package:flutter/material.dart';
import '../services/qr_matrix.dart';

class TbfQrCode extends StatelessWidget {
  final String data;
  final double size;
  final Color color;

  const TbfQrCode({
    super.key,
    required this.data,
    this.size = 128,
    this.color = const Color(0xFF0F172A),
  });

  @override
  Widget build(BuildContext context) {
    final matrix = TbfQrMatrix.encode(data);
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: CustomPaint(
        painter: _QrPainter(matrix: matrix, color: color),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  final TbfQrMatrix matrix;
  final Color color;

  _QrPainter({required this.matrix, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final cell = size.width / matrix.size;
    for (var r = 0; r < matrix.size; r++) {
      for (var c = 0; c < matrix.size; c++) {
        if (matrix.modules[r][c]) {
          canvas.drawRect(
            Rect.fromLTWH(c * cell, r * cell, cell + 0.35, cell + 0.35),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) =>
      oldDelegate.matrix.size != matrix.size || oldDelegate.color != color;
}
