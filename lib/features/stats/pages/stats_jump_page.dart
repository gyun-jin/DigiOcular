import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';

// DB에서 파싱한 도약 페이지용 하루치 통합 데이터 모델
class JumpSessionData {
  final DateTime playDate;
  final String gameType;
  final double lossOfFixation;
  final double latencyMs;
  final double baseLatencyMs;
  final double baseAccuracy;
  final List<_XY> gazeLogs;

  JumpSessionData({
    required this.playDate,
    required this.gameType,
    required this.lossOfFixation,
    required this.latencyMs,
    required this.baseLatencyMs,
    required this.baseAccuracy,
    required this.gazeLogs,
  });
}

class StatsJumpPage extends StatefulWidget {
  const StatsJumpPage({super.key});

  @override
  State<StatsJumpPage> createState() => _StatsJumpPageState();
}

class _StatsJumpPageState extends State<StatsJumpPage> {
  int _contentTab = 0;
  bool _isLoading = false;

  // I-Rhythm이 추가된 5개의 게임 타입
  final List<String> _gameTypes = ['SaccadeMole', 'EyeGo', 'FruitsOrBoom', 'TailBreaker', 'I-Rhythm'];

  // 선택한 날짜
  DateTime _selectedDate = DateTime.now();

  // 파이어베이스에서 가져온 이번 주 데이터 보관함
  List<JumpSessionData> _weeklySessions = [];

  final TooltipBehavior _tooltip = TooltipBehavior(
    enable: true,
    canShowMarker: true,
    header: '',
  );

  @override
  void initState() {
    super.initState();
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

      List<JumpSessionData> fetched = [];
      for (var doc in snap.docs) {
        final data = doc.data();
        final playDate = (data['play_date'] as Timestamp?)?.toDate() ?? DateTime.now();
        final gameType = data['game_type'] ?? '';

        // 지표들 파싱
        final lossOfFixation = (data['loss_of_fixation'] as num?)?.toDouble() ?? 0.0;
        final latencyMs = (data['latency_ms'] as num?)?.toDouble() ?? 0.0;
        final baseLatencyMs = (data['base_latency_ms'] as num?)?.toDouble() ?? 0.0;
        final baseAccuracy = (data['base_accuracy'] as num?)?.toDouble() ?? 0.0;

        // logs 배열에서 시선 좌표(gazeX, gazeY) 추출
        List<_XY> gazeLogs = [];
        if (data['logs'] is List) {
          for (var log in data['logs']) {
            final gx = (log['gazeX'] as num?)?.toDouble() ?? 0.0;
            final gy = (log['gazeY'] as num?)?.toDouble() ?? 0.0;
            gazeLogs.add(_XY(gx, gy));
          }
        }

        fetched.add(JumpSessionData(
          playDate: playDate,
          gameType: gameType,
          lossOfFixation: lossOfFixation,
          latencyMs: latencyMs,
          baseLatencyMs: baseLatencyMs,
          baseAccuracy: baseAccuracy,
          gazeLogs: gazeLogs,
        ));
      }

      setState(() {
        _weeklySessions = fetched;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("도약 주간 데이터 불러오기 에러: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 특정 날짜 & 선택된 게임의 최신 데이터 반환
  JumpSessionData? _getFilteredDataForDay(DateTime d) {
    final targetGame = _gameTypes[_contentTab];
    final targetKey = _dateOnly(d);

    final dayLogs = _weeklySessions.where((s) =>
    _dateOnly(s.playDate).isAtSameMomentAs(targetKey) && s.gameType == targetGame
    ).toList();

    if (dayLogs.isEmpty) return null;

    // 가장 최근 플레이 기록을 가져오기 위해 정렬
    dayLogs.sort((a, b) => b.playDate.compareTo(a.playDate));
    return dayLogs.first;
  }

  // 게임별 요청하신 지표에 맞춘 차트 시리즈 생성
  List<CartesianSeries<_WeekPoint, String>> _buildChartSeries() {
    final start = _startOfWeekMonday(_selectedDate);
    final days = List.generate(7, (i) => _dateOnly(start.add(Duration(days: i))));
    List<String> xLabels = days.map((d) => '${d.month}/${d.day}').toList();

    List<_WeekPoint> lossData = [];
    List<_WeekPoint> latencyData = [];
    List<_WeekPoint> baseLatencyData = [];
    List<_WeekPoint> accuracyData = [];

    for (int i = 0; i < 7; i++) {
      final session = _getFilteredDataForDay(days[i]);
      lossData.add(_WeekPoint(xLabels[i], session?.lossOfFixation ?? 0));
      // latency_ms가 비어있을 경우를 대비해 base_latency_ms도 확인
      latencyData.add(_WeekPoint(xLabels[i], (session?.latencyMs != 0 ? session?.latencyMs : session?.baseLatencyMs) ?? 0));
      baseLatencyData.add(_WeekPoint(xLabels[i], session?.baseLatencyMs ?? 0));
      accuracyData.add(_WeekPoint(xLabels[i], session?.baseAccuracy ?? 0));
    }

    final String gameType = _gameTypes[_contentTab];
    List<CartesianSeries<_WeekPoint, String>> seriesList = [];

    // Saccade: loss_of_fixation, latency_ms
    if (gameType == 'SaccadeMole') {
      seriesList.add(_buildLineSeries('Loss of Fixation', lossData, const Color(0xFFE66A6A)));
      seriesList.add(_buildLineSeries('Latency (ms)', latencyData, const Color(0xFF2F6F7C)));
    }
    // EyeGo: base_latency_ms
    else if (gameType == 'EyeGo') {
      seriesList.add(_buildLineSeries('Base Latency', baseLatencyData, const Color(0xFF2F6F7C)));
    }
    // FruitsOrBoom: loss_of_fixation, base_latency_ms
    else if (gameType == 'FruitsOrBoom') {
      seriesList.add(_buildLineSeries('Loss of Fixation', lossData, const Color(0xFFE66A6A)));
      seriesList.add(_buildLineSeries('Base Latency', baseLatencyData, const Color(0xFF2F6F7C)));
    }
    // TailBreaker: base_latency_ms
    else if (gameType == 'TailBreaker') {
      seriesList.add(_buildLineSeries('Base Latency', baseLatencyData, const Color(0xFF2F6F7C)));
    }
    // I-Rhythm: base_accuracy, base_latency_ms
    else if (gameType == 'I-Rhythm') {
      seriesList.add(_buildLineSeries('Accuracy', accuracyData, const Color(0xFFF2A359)));
      seriesList.add(_buildLineSeries('Base Latency', baseLatencyData, const Color(0xFF2F6F7C)));
    }

    return seriesList;
  }

  LineSeries<_WeekPoint, String> _buildLineSeries(String name, List<_WeekPoint> data, Color color) {
    return LineSeries<_WeekPoint, String>(
      name: name,
      dataSource: data,
      xValueMapper: (p, _) => p.label,
      yValueMapper: (p, _) => p.value,
      color: color,
      width: 3,
      markerSettings: const MarkerSettings(isVisible: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedSession = _getFilteredDataForDay(_selectedDate);
    final String gameType = _gameTypes[_contentTab];

    // 카드에 보여줄 텍스트 설정
    String card1Title = ''; String card1Value = '';
    String card2Title = ''; String card2Value = '';

    if (gameType == 'SaccadeMole') {
      card1Title = 'Loss of Fixation'; card1Value = '${selectedSession?.lossOfFixation.toInt() ?? 0}';
      card2Title = 'Latency'; card2Value = '${(selectedSession?.latencyMs != 0 ? selectedSession?.latencyMs : selectedSession?.baseLatencyMs)?.toStringAsFixed(1) ?? 0}ms';
    } else if (gameType == 'EyeGo') {
      card1Title = 'Base Latency'; card1Value = '${selectedSession?.baseLatencyMs.toStringAsFixed(1) ?? 0}ms';
      card2Title = '기록 없음'; card2Value = '-';
    } else if (gameType == 'FruitsOrBoom') {
      card1Title = 'Loss of Fixation'; card1Value = '${selectedSession?.lossOfFixation.toInt() ?? 0}';
      card2Title = 'Base Latency'; card2Value = '${selectedSession?.baseLatencyMs.toStringAsFixed(1) ?? 0}ms';
    } else if (gameType == 'TailBreaker') {
      card1Title = 'Base Latency'; card1Value = '${selectedSession?.baseLatencyMs.toStringAsFixed(1) ?? 0}ms';
      card2Title = '기록 없음'; card2Value = '-';
    } else if (gameType == 'I-Rhythm') {
      card1Title = 'Accuracy'; card1Value = '${selectedSession?.baseAccuracy.toStringAsFixed(1) ?? 0}';
      card2Title = 'Base Latency'; card2Value = '${selectedSession?.baseLatencyMs.toStringAsFixed(1) ?? 0}ms';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TopBar(
          contentTab: _contentTab,
          date: _selectedDate,
          labels: _gameTypes,
          onTabChanged: (v) => setState(() => _contentTab = v),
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
  final List<String> labels;
  final ValueChanged<int> onTabChanged;
  final VoidCallback onPickDate;

  const _TopBar({
    required this.contentTab,
    required this.date,
    required this.labels,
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
            labels: labels,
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
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      decoration: BoxDecoration(color: const Color(0xFFE9F0F2), borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: List.generate(labels.length, (i) {
          final selected = i == index;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: InkWell(
                onTap: () => onChanged(i),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10), // 가로 패딩 제거하고
                  alignment: Alignment.center, // 텍스트 중앙 정렬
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
              flex: 3,
              child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF203137))),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 4,
              child: Text(
                scoreText,
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.primary, height: 1.0),
              ),
            )
          ],
        ),
      ),
    );
  }
}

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
      legend: Legend(isVisible: true, position: LegendPosition.bottom),

      primaryXAxis: CategoryAxis(
        majorTickLines: const MajorTickLines(size: 0),
        axisLine: const AxisLine(width: 0),
        labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF6B7B80)),
        majorGridLines: const MajorGridLines(width: 1, color: Color(0xFFD7E0E4), dashArray: <double>[3, 3]),
      ),

      primaryYAxis: NumericAxis(
        axisLine: const AxisLine(width: 0),
        majorTickLines: const MajorTickLines(size: 0),
        labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF6B7B80)),
        majorGridLines: const MajorGridLines(width: 1, color: Color(0xFFE6EEF1)),
      ),

      series: seriesList,
    );
  }
}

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