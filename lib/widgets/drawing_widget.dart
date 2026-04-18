// lib/widgets/drawing_widget.dart

import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

class DrawingWidget extends StatefulWidget {
  final String initialImage;
  final Function(String) onImageCaptured;

  const DrawingWidget({super.key, required this.initialImage, required this.onImageCaptured});

  @override
  State<DrawingWidget> createState() => _DrawingWidgetState();
}

class _DrawingWidgetState extends State<DrawingWidget> {
  final GlobalKey _repaintKey = GlobalKey();
  List<List<double>> _strokes = [];
  List<double> _currentStroke = [];
  ui.Image? _backgroundImage;

  @override
  void initState() {
    super.initState();
    if (widget.initialImage.isNotEmpty) {
      _loadBackgroundImage();
    }
  }

  Future<void> _loadBackgroundImage() async {
    final bytes = base64Decode(widget.initialImage);
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    setState(() {
      _backgroundImage = frame.image;
    });
  }

  Future<void> _captureImage() async {
    final boundary = _repaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return;

    final image = await boundary.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) return;

    final pngBytes = byteData.buffer.asUint8List();
    final base64String = base64Encode(pngBytes);
    widget.onImageCaptured(base64String);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: RepaintBoundary(
        key: _repaintKey,
        child: GestureDetector(
          onPanStart: (details) {
            setState(() {
              _currentStroke = [details.localPosition.dx, details.localPosition.dy];
            });
          },
          onPanUpdate: (details) {
            setState(() {
              _currentStroke.add(details.localPosition.dx);
              _currentStroke.add(details.localPosition.dy);
            });
          },
          onPanEnd: (details) {
            setState(() {
              _strokes.add(List.from(_currentStroke));
              _currentStroke = [];
            });
            _captureImage();
          },
          child: CustomPaint(
            painter: DrawingPainter(_strokes, _currentStroke, _backgroundImage),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class DrawingPainter extends CustomPainter {
  final List<List<double>> strokes;
  final List<double> currentStroke;
  final ui.Image? backgroundImage;

  DrawingPainter(this.strokes, this.currentStroke, this.backgroundImage);

  @override
  void paint(Canvas canvas, Size size) {
    if (backgroundImage != null) {
      paintImage(
        canvas: canvas,
        rect: Rect.fromLTWH(0, 0, size.width, size.height),
        image: backgroundImage!,
        fit: BoxFit.contain,
      );
    }

    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (var stroke in strokes) {
      for (int i = 0; i < stroke.length - 2; i += 2) {
        final p1 = Offset(stroke[i], stroke[i + 1]);
        final p2 = Offset(stroke[i + 2], stroke[i + 3]);
        canvas.drawLine(p1, p2, paint);
      }
    }

    for (int i = 0; i < currentStroke.length - 2; i += 2) {
      final p1 = Offset(currentStroke[i], currentStroke[i + 1]);
      final p2 = Offset(currentStroke[i + 2], currentStroke[i + 3]);
      canvas.drawLine(p1, p2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}