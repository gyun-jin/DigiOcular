import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:io';
import 'package:syncfusion_flutter_charts/charts.dart';

import '../home/home_page.dart';

class ChartData {
  ChartData(this.time, this.posRight, this.posLeft);
  final double time;
  final double posRight;
  final double posLeft;
}

class HeterophoriaResultPage extends StatefulWidget {
  final String analysisJson;

  const HeterophoriaResultPage({Key? key, required this.analysisJson}) : super(key: key);

  @override
  State<HeterophoriaResultPage> createState() => _HeterophoriaResultPageState();
}

class _HeterophoriaResultPageState extends State<HeterophoriaResultPage> {
  List<ChartData> chartData = [];
  late TooltipBehavior _tooltipBehavior;
  late ZoomPanBehavior _zoomPanBehavior;

  bool _isSaving = false;
  // MainActivity에서 내려주는 값
  double redS = double.nan;
  double greenS = double.nan; // 가림 제거 "순간" 1프레임 S
  double sDelta = double.nan;
  double uncoverTimeSec = double.nan;
  String statusText = "분석 중...";
  Color statusColor = Colors.black;

  String? capturedImagePath;

  @override
  void initState() {
    super.initState();
    _tooltipBehavior = TooltipBehavior(enable: true, header: '홍채 위치 비율');
    _zoomPanBehavior = ZoomPanBehavior(enablePinching: true, enablePanning: true, enableDoubleTapZooming: true);
    _parseData();
  }

  void _parseData() {
    try {
      final Map<String, dynamic> parsed = jsonDecode(widget.analysisJson);

      // MainActivity에서 내려준 값 파싱
      redS = (parsed['redS'] as num?)?.toDouble() ?? double.nan;
      greenS = (parsed['greenS'] as num?)?.toDouble() ?? double.nan;
      sDelta = (parsed['sDelta'] as num?)?.toDouble() ?? double.nan;
      uncoverTimeSec = (parsed['uncoverTimeSec'] as num?)?.toDouble() ?? double.nan;

      final String? statusFromNative = parsed['statusText'] as String?;
      if (statusFromNative != null && statusFromNative.isNotEmpty) {
        statusText = statusFromNative;
      } else {
        // 백업 판정(혹시라도 native가 안 내려줄 때)
        if (sDelta.isNaN) {
          statusText = "측정 실패";
        } else if (sDelta <= 1.139) {
          statusText = "정상";
        } else if (sDelta >= 1.333) {
          statusText = "사위 의심";
        } else {
          statusText = "사위 위험";
        }
      }

      if (statusText == "정상") {
        statusColor = Colors.green;
      } else if (statusText == "사위 의심") {
        statusColor = Colors.redAccent;
      } else if (statusText == "사위 위험") {
        statusColor = Colors.deepOrange;
      } else {
        statusColor = Colors.grey;
      }

      capturedImagePath = parsed['capturedImagePath'] as String?;
      if (capturedImagePath != null && capturedImagePath!.isEmpty) {
        capturedImagePath = null;
      }

      final List<dynamic> data = parsed['data'] ?? [];
      if (data.isEmpty) {
        setState(() {});
        return;
      }

      // 그래프는 posRight/posLeft로 유지 (10초 영상 기준)
      // Gap(가림) 시각화: bothVisible이 false인 구간에서 선을 끊어줌
      for (int i = 0; i < data.length; i++) {
        double timeSec = (data[i]['time'] as num).toDouble() / 1000.0;

        double posRight = (data[i]['posRight'] as num?)?.toDouble() ?? -1.0;
        double posLeft = (data[i]['posLeft'] as num?)?.toDouble() ?? -1.0;

        bool isRightVisible = (data[i]['isRightVisible'] as bool?) ?? false;
        bool isLeftVisible = (data[i]['isLeftVisible'] as bool?) ?? false;

        // 가림/눈감음이면 NaN 처리해서 그래프 끊김
        if (!isRightVisible || posRight == -1.0 || posRight < 0.2 || posRight > 0.8) posRight = double.nan;
        if (!isLeftVisible || posLeft == -1.0 || posLeft < 0.2 || posLeft > 0.8) posLeft = double.nan;

        // 시간 간격이 크게 벌어지면 강제로 gap 추가 (원래 로직 유지)
        if (chartData.isNotEmpty) {
          double prevTime = chartData.last.time;
          if (timeSec - prevTime > 0.25) {
            chartData.add(ChartData(prevTime + 0.1, double.nan, double.nan));
          }
        }

        chartData.add(ChartData(timeSec, posRight, posLeft));
      }

      setState(() {});
    } catch (e) {
      debugPrint("파싱 에러: $e");
      statusText = "오류 발생";
      statusColor = Colors.grey;
      setState(() {});
    }
  }

  Future<void> _saveResultAndFinish() async {
    setState(() => _isSaving = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("로그인된 사용자가 없습니다.");

      String? downloadUrl;

      // 사진 Storage 업로드
      if (capturedImagePath != null && File(capturedImagePath!).existsSync()) {
        final file = File(capturedImagePath!);
        final fileName = 'phoria_${DateTime.now().millisecondsSinceEpoch}.jpg';

        final storageRef = FirebaseStorage.instance
            .ref().child('users').child(user.uid).child('phoria_images').child(fileName);

        await storageRef.putFile(file);
        downloadUrl = await storageRef.getDownloadURL();
      }

      // Firestore DB 저장
      await FirebaseFirestore.instance
          .collection('users').doc(user.uid).collection('phoria_results').add({
        'redS': redS,
        'greenS': greenS,
        'sDelta': sDelta,
        'uncoverTimeSec': uncoverTimeSec,
        'statusText': statusText,
        'imageUrl': downloadUrl,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 완료 후 홈으로
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const HomePage()),
              (route) => false,
        );
      }
    } catch (e) {
      debugPrint("저장 에러: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('결과 저장 중 오류가 발생했습니다: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFB8C7CE),
      appBar: AppBar(
        title: const Text('사위 측정 결과', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: chartData.isEmpty
          ? const Center(child: Text("데이터가 없습니다."))
          : SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              _buildResultCard(),
              const SizedBox(height: 20),
              _buildGraphCard(),
              const SizedBox(height: 20),
              _buildRecommendationCard(),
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
                onPressed: _isSaving ? null : _saveResultAndFinish,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7EA4BC),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                // 🔥 로딩 중일 땐 동그라미 뺑뺑이, 아닐 땐 글자 띄우기!
                child: _isSaving
                    ? const SizedBox(
                  width: 24, height: 24,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
                    : const Text(
                  '확인 및 저장',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard() {
    String redSText = redS.isNaN ? "-" : redS.toStringAsFixed(3);
    String greenSText = greenS.isNaN ? "-" : greenS.toStringAsFixed(3);
    String deltaText = sDelta.isNaN ? "-" : sDelta.toStringAsFixed(3);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F2F2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (capturedImagePath != null) ...[
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Transform.flip(
                  flipX: true,
                  child: Image.file(
                    File(capturedImagePath!),
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 120,
                      width: double.infinity,
                      color: Colors.grey.shade300,
                      child: const Center(child: Text("이미지 로드 실패")),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
          const Text("S값 기반 사위 판별", style: TextStyle(fontSize: 14, color: Colors.black54)),
          const SizedBox(height: 8),

          // 빨강/초록 S + 변화량(Sdelta)
          Row(
            children: [
              Expanded(
                child: _metricTile(
                  title: "빨강 S(기준)",
                  value: redSText,
                  sub: "0~5초",
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _metricTile(
                  title: "초록 S(가림 제거 순간)",
                  value: greenSText,
                  sub: "5~10초 중 uncover",
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _metricTile(
            title: "변화 S(비율)",
            value: deltaText,
            sub: "max(green/red, red/green)",
            fullWidth: true,
          ),

          const Divider(height: 30, thickness: 1),

          Text(
            statusText,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: statusColor),
          ),
          const SizedBox(height: 6),
          Text(
            (uncoverTimeSec.isNaN || uncoverTimeSec < 0)
                ? "가림 제거 순간을 인식하지 못했습니다."
                : "가림 제거 순간: ${uncoverTimeSec.toStringAsFixed(1)}초",
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),

          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child : const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("정상: 변화 S ≤ 1.139", style: TextStyle(fontSize: 12, color: Colors.green)),
                SizedBox(height: 4),
                Text("사위 위험: 1.140 ~ 1.332 (주의 요망)", style: TextStyle(fontSize: 12, color: Colors.deepOrange)),
                SizedBox(height: 4),
                Text("사위 의심: 변화 S ≥ 1.333", style: TextStyle(fontSize: 12, color: Colors.redAccent)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricTile({
    required String title,
    required String value,
    required String sub,
    bool fullWidth = false,
  }) {
    final tile = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 6),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(sub, style: const TextStyle(fontSize: 11, color: Colors.black45)),
        ],
      ),
    );

    if (!fullWidth) return tile;
    return SizedBox(width: double.infinity, child: tile);
  }

  Widget _buildGraphCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F2F2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("안각-홍채 위치 추적", style: TextStyle(fontSize: 16, color: Colors.black54)),
              Text("※ 0.5가 정중앙", style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 250,
            child: SfCartesianChart(
              legend: Legend(isVisible: true, position: LegendPosition.bottom),
              tooltipBehavior: _tooltipBehavior,
              zoomPanBehavior: _zoomPanBehavior,
              primaryXAxis: NumericAxis(
                title: AxisTitle(text: '시간 (초)', textStyle: const TextStyle(fontSize: 10)),
                majorGridLines: const MajorGridLines(width: 0),
              ),
              primaryYAxis: NumericAxis(
                minimum: 0.2,
                maximum: 0.8,
                axisLine: const AxisLine(width: 0),
              ),
              series: <CartesianSeries>[
                LineSeries<ChartData, double>(
                  name: '우안',
                  dataSource: chartData,
                  xValueMapper: (ChartData data, _) => data.time,
                  yValueMapper: (ChartData data, _) => data.posRight,
                  color: Colors.redAccent,
                  width: 2,
                  markerSettings: const MarkerSettings(isVisible: true, shape: DataMarkerType.circle, height: 4, width: 4),
                  emptyPointSettings: const EmptyPointSettings(mode: EmptyPointMode.gap),
                ),
                LineSeries<ChartData, double>(
                  name: '좌안',
                  dataSource: chartData,
                  xValueMapper: (ChartData data, _) => data.time,
                  yValueMapper: (ChartData data, _) => data.posLeft,
                  color: Colors.blueAccent,
                  width: 2,
                  markerSettings: const MarkerSettings(isVisible: true, shape: DataMarkerType.circle, height: 4, width: 4),
                  emptyPointSettings: const EmptyPointSettings(mode: EmptyPointMode.gap),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationCard() {
    String title = "";
    String description = "";

    if (statusText == "정상") {
      title = "눈 건강 관리";
      description = "양쪽 눈의 정렬 상태가 안정적입니다. 스마트폰 사용 중간중간 먼 곳을 바라보며 눈의 피로를 풀어주세요.";
    } else if (statusText == "사위 의심" || statusText == "사위 위험") {
      title = "초점 융합 훈련 (폭주 훈련)";
      description = "가림을 뗀 직후 초점 융합이 흔들리는 양상이 감지되었습니다. 연필을 코끝으로 천천히 당겨보며 두 눈의 초점을 모으는 훈련이 도움이 될 수 있습니다.";
    } else {
      title = "재측정 권장";
      description = "가림 제거 순간을 명확히 인식하지 못했습니다. 불투명한 물건으로 눈을 확실히 가린 후 완전히 떼어주세요.";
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
}