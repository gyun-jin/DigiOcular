import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../home/home_page.dart';

class StrabismusResultPage extends StatelessWidget {
  final String imagePath;
  final String analysisJson;

  const StrabismusResultPage({
    Key? key,
    required this.imagePath,
    required this.analysisJson,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> resultData = jsonDecode(analysisJson);

    // 안전하게 double로 변환
    final double sRight = (resultData['sRight'] as num).toDouble();
    final double sLeft = (resultData['sLeft'] as num).toDouble();
    final double sValue = (resultData['S'] as num?)?.toDouble() ?? 0.0;

    // 🌟 코틀린에서 보내주는 '상태 텍스트'를 직접 받아옵니다. (에러의 원인이었던 bool 변수들 삭제)
    final String statusText = resultData['statusText'] ?? "측정 불가";

    // 🌟 상태별 색상 지정
    Color statusColor;
    if (statusText == "정상") {
      statusColor = Colors.green;
    } else if (statusText == "사시 위험") {
      statusColor = Colors.orange;
    } else {
      statusColor = Colors.redAccent;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFB8C7CE),
      appBar: AppBar(
        title: const Text('사시 측정 결과', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              _buildResultCard(context, resultData, sLeft, sRight, sValue, statusText, statusColor),
              const SizedBox(height: 20),
              _buildRecommendationCard(statusText),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('재촬영', style: TextStyle(color: Colors.black54, fontSize: 16)),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => const HomePage()), // 홈 화면으로 이동
                        (route) => false,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7EA4BC),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('확인', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(BuildContext context, Map<String, dynamic> resultData, double sLeft, double sRight, double sValue, String status, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F2F2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FutureBuilder<ui.Image>(
            future: _loadImage(imagePath),
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                final image = snapshot.data!;
                final cropRect = resultData['cropRect'];

                final double cropW = (cropRect['right'] as num).toDouble() - (cropRect['left'] as num).toDouble();
                final double cropH = (cropRect['bottom'] as num).toDouble() - (cropRect['top'] as num).toDouble();
                final double imageRatio = (cropW * image.width) / (cropH * image.height);

                return ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: imageRatio,
                    child: CustomPaint(
                      painter: EyeCropperPainter(
                        image: image,
                        cropRectData: cropRect,
                        pointsData: resultData['points'],
                      ),
                    ),
                  ),
                );
              }
              return const Center(child: CircularProgressIndicator());
            },
          ),
          const SizedBox(height: 20),
          const Text("비율 상세 (L1/L2, R1/R2)", style: TextStyle(fontSize: 14, color: Colors.black54)),
          const SizedBox(height: 5),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("왼쪽 비율 = ${sLeft.toStringAsFixed(4)}", style: const TextStyle(fontSize: 14)),
                  const SizedBox(height: 4),
                  Text("오른쪽 비율 = ${sRight.toStringAsFixed(4)}", style: const TextStyle(fontSize: 14)),
                  const SizedBox(height: 8),
                  Text("최종 S값 = ${sValue.toStringAsFixed(4)}", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text("정상: ~ 1.139", style: TextStyle(fontSize: 12, color: Colors.green)),
                  Text("위험: 1.140 ~ 1.332", style: TextStyle(fontSize: 12, color: Colors.orange)),
                  Text("사시: 1.333 ~", style: TextStyle(fontSize: 12, color: Colors.redAccent)),
                ],
              )
            ],
          ),
          const Divider(height: 30, thickness: 1),
          Text(
            status,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationCard(String status) {
    String title = "";
    String description = "";

    if (status == "정상") {
      title = "눈 건강 관리";
      description = "현재 눈 상태는 건강합니다. 지속적인 관리로 건강한 눈을 유지하세요.";
    } else if (status == "사시 위험") {
      title = "주의 및 예방";
      description = "사시 위험 단계입니다. 눈의 피로를 풀어주고 정기적인 관찰이 필요합니다.";
    } else {
      title = "리듬 맞추기";
      description = "“도약”을 개선하기 위한 콘텐츠로 두 눈이 한 물체만 볼 수 있도록 훈련한다.";
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F2F2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("콘텐츠 추천", style: TextStyle(fontSize: 16, color: Colors.black54)),
          const SizedBox(height: 15),
          Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const Divider(height: 30, thickness: 1),
          Text(description, style: const TextStyle(fontSize: 14, height: 1.5)),
        ],
      ),
    );
  }

  Future<ui.Image> _loadImage(String path) async {
    final data = await File(path).readAsBytes();
    final codec = await ui.instantiateImageCodec(data);
    final frame = await codec.getNextFrame();
    return frame.image;
  }
}

class EyeCropperPainter extends CustomPainter {
  final ui.Image image;
  final Map<String, dynamic> cropRectData;
  final List<dynamic> pointsData;

  EyeCropperPainter({required this.image, required this.cropRectData, required this.pointsData});

  @override
  void paint(Canvas canvas, Size size) {
    final Rect srcRect = Rect.fromLTRB(
      (cropRectData['left'] as num).toDouble() * image.width,
      (cropRectData['top'] as num).toDouble() * image.height,
      (cropRectData['right'] as num).toDouble() * image.width,
      (cropRectData['bottom'] as num).toDouble() * image.height,
    );

    final Rect dstRect = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawImageRect(image, srcRect, dstRect, Paint()..filterQuality = FilterQuality.high);

    final double scaleX = size.width / srcRect.width;
    final double scaleY = size.height / srcRect.height;

    Map<String, Offset> parsedPoints = {};
    for (var point in pointsData) {
      final double originalX = (point['x'] as num).toDouble() * image.width;
      final double originalY = (point['y'] as num).toDouble() * image.height;
      final double drawX = (originalX - srcRect.left) * scaleX;
      final double drawY = (originalY - srcRect.top) * scaleY;
      parsedPoints[point['type']] = Offset(drawX, drawY);
    }

    Paint linePaint = Paint()
      ..color = const Color(0xFF4DB6AC)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    if (parsedPoints.containsKey('R_OUTER') && parsedPoints.containsKey('R_IRIS')) canvas.drawLine(parsedPoints['R_OUTER']!, parsedPoints['R_IRIS']!, linePaint);
    if (parsedPoints.containsKey('R_INNER') && parsedPoints.containsKey('R_IRIS')) canvas.drawLine(parsedPoints['R_INNER']!, parsedPoints['R_IRIS']!, linePaint);
    if (parsedPoints.containsKey('L_INNER') && parsedPoints.containsKey('L_IRIS')) canvas.drawLine(parsedPoints['L_INNER']!, parsedPoints['L_IRIS']!, linePaint);
    if (parsedPoints.containsKey('L_OUTER') && parsedPoints.containsKey('L_IRIS')) canvas.drawLine(parsedPoints['L_OUTER']!, parsedPoints['L_IRIS']!, linePaint);

    for (var entry in parsedPoints.entries) {
      Color pointColor = entry.key.contains("IRIS") ? const Color(0xFF4DB6AC) : const Color(0xFFE57373);
      canvas.drawCircle(entry.value, 2.5, Paint()..color = pointColor);
      canvas.drawCircle(entry.value, 1.0, Paint()..color = Colors.white);
    }

    void drawText(String text, Offset p1, Offset p2) {
      Offset midPoint = Offset((p1.dx + p2.dx) / 2, ((p1.dy + p2.dy) / 2) - 10);
      TextPainter textPainter = TextPainter(
        text: TextSpan(text: text, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(midPoint.dx - (textPainter.width / 2), midPoint.dy));
    }

    if (parsedPoints.containsKey('R_OUTER') && parsedPoints.containsKey('R_IRIS')) drawText('L2', parsedPoints['R_OUTER']!, parsedPoints['R_IRIS']!);
    if (parsedPoints.containsKey('R_INNER') && parsedPoints.containsKey('R_IRIS')) drawText('L1', parsedPoints['R_INNER']!, parsedPoints['R_IRIS']!);
    if (parsedPoints.containsKey('L_INNER') && parsedPoints.containsKey('L_IRIS')) drawText('R1', parsedPoints['L_INNER']!, parsedPoints['L_IRIS']!);
    if (parsedPoints.containsKey('L_OUTER') && parsedPoints.containsKey('L_IRIS')) drawText('R2', parsedPoints['L_OUTER']!, parsedPoints['L_IRIS']!);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}