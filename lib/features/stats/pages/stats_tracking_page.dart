import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';

// DB에서 파싱한 하루치 통합 데이터 모델
class SessionData {
  final DateTime playDate;
  final String gameType;
  final double baseAccuracy;
  final double baseRmse;
  final double lossOfFixation;
  final List<_XY> gazeLogs;

  SessionData({
    required this.playDate,
    required this.gameType,
    required this.baseAccuracy,
    required this.baseRmse,
    required this.lossOfFixation,
    required this.gazeLogs,
  });
}

class StatsTrackingPage extends StatefulWidget {
  const StatsTrackingPage({super.key});

  @override
  State<StatsTrackingPage> createState() => _StatsTrackingPageState();
}

class _StatsTrackingPageState extends State<StatsTrackingPage> {
  int _contentTab = 0;
  bool _isLoading = false;

  final List<String> _gameTypes = ['SaccadeMole', 'EyeGo', 'FruitsOrBoom', 'TailBreaker'];

  // 선택한 날짜
  DateTime _selectedDate = DateTime.now();

  // 파이어베이스에서 가져온 이번 주 데이터 보관함
  List<SessionData> _weeklySessions = [];

  final TooltipBehavior _tooltip = TooltipBehavior(
    enable: true,
    canShowMarker: true,
    header: '',
  );

  @override
  void initState() {
    super.initState();
    // 시작할 때 오늘 날짜 기준으로 이번 주 데이터 불러오기
    _fetchWeeklyData(_selectedDate);
  }

  // 선택한 날짜가 속한 '주(월~일)'의 데이터를 DB에서 가져오는 함수
  Future<void> _fetchWeeklyData(DateTime date) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      final startOfWeek = _startOfWeekMonday(date);
      final endOfWeek = startOfWeek.add(const Duration(days: 6, hours: 23, minutes: 59, seconds: 59));

      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('SessionResult')
          .where('play_date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfWeek))
          .where('play_date', isLessThanOrEqualTo: Timestamp.fromDate(endOfWeek))
          .get();

      if (!mounted) return;

      List<SessionData> fetched = [];
      for (var doc in snap.docs) {
        final data = doc.data();
        final playDate = (data['play_date'] as Timestamp?)?.toDate() ?? DateTime.now();
        final gameType = data['game_type'] ?? '';
        final baseAccuracy = (data['base_accuracy'] as num?)?.toDouble() ?? 0.0;
        final baseRmse = (data['base_rmse'] as num?)?.toDouble() ?? 0.0;
        final lossOfFixation = (data['loss_of_fixation'] as num?)?.toDouble() ?? 0.0;

        // logs 배열에서 시선 좌표(gazeX, gazeY) 추출
        List<_XY> gazeLogs = [];
        if (data['logs'] is List) {
          for (var log in data['logs']) {
            final gx = (log['gazeX'] as num?)?.toDouble() ?? 0.0;
            final gy = (log['gazeY'] as num?)?.toDouble() ?? 0.0;
            gazeLogs.add(_XY(gx, gy));
          }
        }

        fetched.add(SessionData(
          playDate: playDate,
          gameType: gameType,
          baseAccuracy: baseAccuracy,
          baseRmse: baseRmse,
          lossOfFixation: lossOfFixation,
          gazeLogs: gazeLogs,
        ));
      }

      setState(() {
        _weeklySessions = fetched;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("주간 통계 데이터 불러오기 에러: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 특정 날짜 & 선택된 게임의 데이터를 반환 (최신 1개 사용)
  SessionData? _getFilteredDataForDay(DateTime d) {
    final targetGame = _gameTypes[_contentTab];
    final targetKey = _dateOnly(d);

    // 해당 날짜, 해당 게임의 기록들 찾기
    final dayLogs = _weeklySessions.where((s) =>
    _dateOnly(s.playDate).isAtSameMomentAs(targetKey) && s.gameType == targetGame
    ).toList();

    if (dayLogs.isEmpty) return null;

    // 가장 나중에 플레이한 데이터 1개 반환
    dayLogs.sort((a, b) => b.playDate.compareTo(a.playDate));
    return dayLogs.first;
  }

  // 주간 그래프 시리즈(Series) 생성 로직 (게임별로 보여주는 지표가 다름)
  List<CartesianSeries<_WeekPoint, String>> _buildChartSeries() {
    final start = _startOfWeekMonday(_selectedDate);
    final days = List.generate(7, (i) => _dateOnly(start.add(Duration(days: i))));

    // x축: 날짜 (ex: 3/2)
    List<String> xLabels = days.map((d) => '${d.month}/${d.day}').toList();

    // 지표별 데이터 리스트 준비
    List<_WeekPoint> accuracyData = [];
    List<_WeekPoint> rmseData = [];
    List<_WeekPoint> lossData = [];

    for (int i = 0; i < 7; i++) {
      final session = _getFilteredDataForDay(days[i]);
      accuracyData.add(_WeekPoint(xLabels[i], session?.baseAccuracy ?? 0));
      rmseData.add(_WeekPoint(xLabels[i], session?.baseRmse ?? 0));
      lossData.add(_WeekPoint(xLabels[i], session?.lossOfFixation ?? 0));
    }

    final String gameType = _gameTypes[_contentTab];
    List<CartesianSeries<_WeekPoint, String>> seriesList = [];

    // 게임별 지표 할당
    if (gameType == 'SaccadeMole' || gameType == 'TailBreaker') {
      seriesList.add(LineSeries<_WeekPoint, String>(
        name: 'Accuracy',
        dataSource: accuracyData,
        xValueMapper: (p, _) => p.label,
        yValueMapper: (p, _) => p.value,
        color: const Color(0xFF2F6F7C),
        width: 3,
        markerSettings: const MarkerSettings(isVisible: true),
      ));
    }

    if (gameType == 'EyeGo' || gameType == 'FruitsOrBoom' || gameType == 'TailBreaker') {
      seriesList.add(LineSeries<_WeekPoint, String>(
        name: 'RMSE',
        dataSource: rmseData,
        xValueMapper: (p, _) => p.label,
        yValueMapper: (p, _) => p.value,
        color: const Color(0xFFF2A359), // 다른 색상으로 구분
        width: 3,
        markerSettings: const MarkerSettings(isVisible: true),
      ));
    }

    if (gameType == 'TailBreaker') {
      seriesList.add(LineSeries<_WeekPoint, String>(
        name: 'Loss of Fixation',
        dataSource: lossData,
        xValueMapper: (p, _) => p.label,
        yValueMapper: (p, _) => p.value,
        color: const Color(0xFFE66A6A),
        width: 3,
        markerSettings: const MarkerSettings(isVisible: true),
      ));
    }

    return seriesList;
  }

  @override
  Widget build(BuildContext context) {
    // 선택한 날짜의 정보 추출 (UI 하단 카드 및 산점도용)
    final selectedSession = _getFilteredDataForDay(_selectedDate);
    final String gameType = _gameTypes[_contentTab];

    // 카드에 보여줄 텍스트 (게임별 지표명 다르게)
    String card1Title = '나의 점수';
    String card1Value = '0점';
    String card2Title = '정확도';
    String card2Value = '0점';

    if (gameType == 'SaccadeMole') {
      card1Title = 'Accuracy'; card1Value = '${selectedSession?.baseAccuracy.toStringAsFixed(1) ?? 0}';
      card2Title = '기록 없음'; card2Value = '-';
    } else if (gameType == 'EyeGo' || gameType == 'FruitsOrBoom') {
      card1Title = 'RMSE'; card1Value = '${selectedSession?.baseRmse.toStringAsFixed(2) ?? 0}';
      card2Title = '기록 없음'; card2Value = '-';
    } else if (gameType == 'TailBreaker') {
      card1Title = 'Accuracy'; card1Value = '${selectedSession?.baseAccuracy.toStringAsFixed(1) ?? 0}';
      card2Title = 'RMSE'; card2Value = '${selectedSession?.baseRmse.toStringAsFixed(2) ?? 0}';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TopBar(
          contentTab: _contentTab,
          date: _selectedDate,
          onTabChanged: (v) {
            setState(() => _contentTab = v);
          },
          onPickDate: _pickDate,
        ),
        const SizedBox(height: 12),

        const Text(
          '일별 세부 지표 그래프',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF203137)),
        ),
        const SizedBox(height: 10),

        _Card(
          child: SizedBox(
            height: 260,
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _WeeklyScoreChart(seriesList: _buildChartSeries(), tooltip: _tooltip),
          ),
        ),

        const SizedBox(height: 14),

        LayoutBuilder(
          builder: (context, c) {
            final twoCols = c.maxWidth >= 520;
            if (twoCols) {
              return Row(
                children: [
                  Expanded(child: _ScoreInfoCard(title: card1Title, scoreText: card1Value)),
                  const SizedBox(width: AppSpacing.gap),
                  Expanded(child: _ScoreInfoCard(title: card2Title, scoreText: card2Value)),
                ],
              );
            }
            return Column(
              children: [
                _ScoreInfoCard(title: card1Title, scoreText: card1Value),
                const SizedBox(height: AppSpacing.gap),
                _ScoreInfoCard(title: card2Title, scoreText: card2Value),
              ],
            );
          },
        ),

        const SizedBox(height: 14),

        const Text(
          '시선 좌표 그래프',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF203137)),
        ),
        const SizedBox(height: 10),

        _Card(
          child: SizedBox(
            height: 200,
            child: _GazeChart(points: selectedSession?.gazeLogs ?? []),
          ),
        ),
      ],
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2035, 12, 31),
    );
    if (picked != null) {
      setState(() => _selectedDate = _dateOnly(picked));
      // 날짜를 바꾸면 해당 주간의 데이터를 다시 불러옴
      _fetchWeeklyData(_selectedDate);
    }
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime _startOfWeekMonday(DateTime d) {
    final k = _dateOnly(d);
    return k.subtract(Duration(days: k.weekday - DateTime.monday));
  }
}

// ---------------- UI 컴포넌트들 ---------------- //

class _TopBar extends StatelessWidget {
  final int contentTab;
  final DateTime date;
  final ValueChanged<int> onTabChanged;
  final VoidCallback onPickDate;

  const _TopBar({
    required this.contentTab,
    required this.date,
    required this.onTabChanged,
    required this.onPickDate,
  });

  @override
  Widget build(BuildContext context) {
    String fmt(DateTime d) {
      final yy = (d.year % 100).toString().padLeft(2, '0');
      final mm = d.month.toString().padLeft(2, '0');
      final dd = d.day.toString().padLeft(2, '0');
      return '$yy-$mm-$dd';
    }

    return Row(
      children: [
        Expanded(
          child: _SegmentTabs(
            index: contentTab,
            labels: const ['SaccadeMole', 'EyeGo', 'FruitsOrBoom', 'TailBreaker'],
            onChanged: onTabChanged,
          ),
        ),
        const SizedBox(width: 10),

        InkWell(
          onTap: onPickDate,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE3EAED)),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today_outlined, size: 16, color: Color(0xFF5E6F75)),
                const SizedBox(width: 8),
                Text(
                  fmt(date),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF203137)),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Color(0xFF5E6F75)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SegmentTabs extends StatelessWidget {
  final int index;
  final List<String> labels;
  final ValueChanged<int> onChanged;

  const _SegmentTabs({
    required this.index,
    required this.labels,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(color: const Color(0xFFE9F0F2), borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: List.generate(labels.length, (i) {
          final selected = i == index;
          return Expanded(
            child: InkWell(
              onTap: () => onChanged(i),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: selected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  labels[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: selected ? const Color(0xFF203137) : const Color(0xFF6B7B80),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 18, offset: const Offset(0, 8)),
        ],
      ),
      child: child,
    );
  }
}

class _ScoreInfoCard extends StatelessWidget {
  final String title;
  final String scoreText;

  const _ScoreInfoCard({required this.title, required this.scoreText});

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: SizedBox(
        height: 110,
        child: Row(
          children: [
            const SizedBox(width: 22),
            Expanded(
              flex: 2,
              child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF203137))),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Text(
                scoreText,
                style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: AppColors.primary, height: 1.0),
              ),
            )
          ],
        ),
      ),
    );
  }
}

// 여러 지표를 한 번에 보여줄 수 있도록 수정된 차트
class _WeeklyScoreChart extends StatelessWidget {
  final List<CartesianSeries<_WeekPoint, String>> seriesList;
  final TooltipBehavior tooltip;

  const _WeeklyScoreChart({required this.seriesList, required this.tooltip});

  @override
  Widget build(BuildContext context) {
    return SfCartesianChart(
      margin: EdgeInsets.zero,
      plotAreaBorderWidth: 0,
      tooltipBehavior: tooltip,
      legend: Legend(isVisible: true, position: LegendPosition.bottom), // 무슨 선인지 알 수 있게

      primaryXAxis: CategoryAxis(
        majorTickLines: const MajorTickLines(size: 0),
        axisLine: const AxisLine(width: 0),
        labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF6B7B80)),
        majorGridLines: const MajorGridLines(width: 1, color: Color(0xFFD7E0E4), dashArray: <double>[3, 3]),
      ),

      primaryYAxis: NumericAxis(
        // maximum 속성을 제거해서 데이터에 맞게 유동적으로 늘어나게 둠 (RMSE와 Accuracy 단위가 다르기 때문)
        axisLine: const AxisLine(width: 0),
        majorTickLines: const MajorTickLines(size: 0),
        labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF6B7B80)),
        majorGridLines: const MajorGridLines(width: 1, color: Color(0xFFE6EEF1)),
      ),

      series: seriesList,
    );
  }
}

// LineSeries에서 ScatterSeries로 변경 (시선 좌표 그대로 찍기)
class _GazeChart extends StatelessWidget {
  final List<_XY> points;
  const _GazeChart({required this.points});

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const Center(child: Text("이 날의 시선 기록이 없습니다.", style: TextStyle(color: Colors.grey)));
    }

    return SfCartesianChart(
      margin: EdgeInsets.zero,
      plotAreaBorderWidth: 0,
      // 산점도이므로 X, Y축 모두 NumericAxis 사용
      primaryXAxis: NumericAxis(
        axisLine: const AxisLine(width: 0),
        majorGridLines: const MajorGridLines(width: 1, color: Color(0xFFE6EEF1), dashArray: <double>[3, 3]),
      ),
      primaryYAxis: NumericAxis(
        axisLine: const AxisLine(width: 0),
        majorGridLines: const MajorGridLines(width: 1, color: Color(0xFFE6EEF1)),
      ),
      series: <CartesianSeries<_XY, double>>[
        ScatterSeries<_XY, double>(
          dataSource: points,
          xValueMapper: (_XY p, _) => p.x,
          yValueMapper: (_XY p, _) => p.y,
          color: const Color(0xFF6F7BFF),
          markerSettings: const MarkerSettings(
            height: 6,
            width: 6,
            shape: DataMarkerType.circle,
          ),
        ),
      ],
    );
  }
}

// ---------------- 헬퍼 클래스 ---------------- //

class _WeekPoint {
  final String label;
  final double value;
  const _WeekPoint(this.label, this.value);
}

class _XY {
  final double x;
  final double y;
  const _XY(this.x, this.y);
}