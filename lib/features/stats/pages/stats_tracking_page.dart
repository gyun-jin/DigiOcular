import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';

class StatsTrackingPage extends StatefulWidget {
  const StatsTrackingPage({super.key});

  @override
  State<StatsTrackingPage> createState() => _StatsTrackingPageState();
}

class _StatsTrackingPageState extends State<StatsTrackingPage> {
  int _contentTab = 0;

  // 선택한 날짜
  DateTime _selectedDate = DateTime(2026, 10, 26);

  // 실제로는 DB/서버에서 가져온다고 치고, 예시 데이터(날짜별 점수/정확도)
  // 날짜 단위로 조회가 가능해야 합니다.
  final List<_DayResult> _results = [
    _DayResult(DateTime(2026, 3, 2), score: 33, accuracy: 72),
    _DayResult(DateTime(2026, 3, 3), score: 44, accuracy: 74),
    _DayResult(DateTime(2026, 3, 4), score: 64, accuracy: 78),
    _DayResult(DateTime(2026, 3, 5), score: 59, accuracy: 76),
    _DayResult(DateTime(2026, 3, 6), score: 75, accuracy: 80),
    _DayResult(DateTime(2026, 3, 7), score: 85, accuracy: 83),
    _DayResult(DateTime(2026, 3, 8), score: 88, accuracy: 84),
  ];

  final TooltipBehavior _tooltip = TooltipBehavior(
    enable: true,
    canShowMarker: true,
    header: '',
    format: 'point.x : point.y점',
  );

  @override
  Widget build(BuildContext context) {
    final selected = _findByDay(_selectedDate);
    final selectedScore = selected?.score ?? 0;
    final selectedAccuracy = selected?.accuracy ?? 0;

    final week = _buildWeekPoints(_selectedDate);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TopBar(
          contentTab: _contentTab,
          date: _selectedDate,
          onTabChanged: (v) => setState(() => _contentTab = v),
          onPickDate: _pickDate,
        ),
        const SizedBox(height: 12),

        const Text(
          '일별 분석 그래프',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: Color(0xFF203137),
          ),
        ),
        const SizedBox(height: 10),

        _Card(
          child: SizedBox(
            height: 260,
            child: _WeeklyScoreChart(
              points: week,
              tooltip: _tooltip,
            ),
          ),
        ),

        const SizedBox(height: 14),

        LayoutBuilder(
          builder: (context, c) {
            final twoCols = c.maxWidth >= 520;
            if (twoCols) {
              return Row(
                children: [
                  Expanded(
                    child: _ScoreInfoCard(
                      title: '나의 점수',
                      scoreText: '${selectedScore}점',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.gap),
                  Expanded(
                    child: _ScoreInfoCard(
                      title: '정확도\n(다른 지표)',
                      scoreText: '${selectedAccuracy}점',
                    ),
                  ),
                ],
              );
            }
            return Column(
              children: [
                _ScoreInfoCard(title: '나의 점수', scoreText: '${selectedScore}점'),
                const SizedBox(height: AppSpacing.gap),
                _ScoreInfoCard(title: '정확도\n(다른 지표)', scoreText: '${selectedAccuracy}점'),
              ],
            );
          },
        ),

        const SizedBox(height: 14),

        const Text(
          '시선 그래프',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: Color(0xFF203137),
          ),
        ),
        const SizedBox(height: 10),

        _Card(
          child: SizedBox(
            height: 140,
            child: _GazeChart(points: _buildGazeDummy()),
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
    }
  }

  // 선택한 날짜가 포함된 "주(7일)"의 점수 그래프 포인트 생성
  // 월요일 시작(weekStart = 월요일)
  List<_WeekPoint> _buildWeekPoints(DateTime selectedDay) {
    final start = _startOfWeekMonday(selectedDay);
    final days = List.generate(7, (i) => _dateOnly(start.add(Duration(days: i))));

    return days.map((d) {
      final r = _findByDay(d);
      final label = '${d.month}/${d.day}';
      return _WeekPoint(label, (r?.score ?? 0).toDouble(), isSelected: _sameDay(d, selectedDay));
    }).toList();
  }

  _DayResult? _findByDay(DateTime d) {
    final key = _dateOnly(d);
    for (final r in _results) {
      if (_sameDay(r.date, key)) return r;
    }
    return null;
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // 월요일 시작 주간
  DateTime _startOfWeekMonday(DateTime d) {
    final k = _dateOnly(d);
    return k.subtract(Duration(days: k.weekday - DateTime.monday));
  }

  List<_XY> _buildGazeDummy() {
    return List<_XY>.generate(120, (i) {
      final x = i.toDouble();
      final y = (i % 20 < 10 ? (i % 10) / 10 : (10 - (i % 10)) / 10) * 2 - 1;
      return _XY(x, y);
    });
  }
}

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
            labels: const ['콘텐츠 1', '콘텐츠 2', '콘텐츠 3'],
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
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF203137),
                  ),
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
      decoration: BoxDecoration(
        color: const Color(0xFFE9F0F2),
        borderRadius: BorderRadius.circular(14),
      ),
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
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 18,
            spreadRadius: 0,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _ScoreInfoCard extends StatelessWidget {
  final String title;
  final String scoreText;

  const _ScoreInfoCard({
    required this.title,
    required this.scoreText,
  });

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: SizedBox(
        height: 110,
        child: Row(
          children: [
            const SizedBox(width: 22,),
            Expanded(
              flex: 2,
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF203137),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex:1,
              child: Text(
                scoreText,
                style: const TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                  height: 1.0,
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}

// 주간 점수 차트 (가로: 7일 날짜 문자열, 세로: 점수)
class _WeeklyScoreChart extends StatelessWidget {
  final List<_WeekPoint> points;
  final TooltipBehavior tooltip;

  const _WeeklyScoreChart({
    required this.points,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return SfCartesianChart(
      margin: EdgeInsets.zero,
      plotAreaBorderWidth: 0,
      tooltipBehavior: tooltip,

      primaryXAxis: CategoryAxis(
        majorTickLines: const MajorTickLines(size: 0),
        axisLine: const AxisLine(width: 0),
        labelStyle: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: Color(0xFF6B7B80),
        ),
        majorGridLines: const MajorGridLines(
          width: 1,
          color: Color(0xFFD7E0E4),
          dashArray: <double>[3, 3], // 세로 점선
        ),
      ),

      primaryYAxis: NumericAxis(
        minimum: 0,
        maximum: 100,
        interval: 25,
        axisLine: const AxisLine(width: 0),
        majorTickLines: const MajorTickLines(size: 0),
        labelStyle: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: Color(0xFF6B7B80),
        ),
        majorGridLines: const MajorGridLines(
          width: 1,
          color: Color(0xFFE6EEF1), // 가로선
        ),
      ),

      series: <CartesianSeries<_WeekPoint, String>>[
        AreaSeries<_WeekPoint, String>(
          dataSource: points,
          xValueMapper: (_WeekPoint p, _) => p.label,
          yValueMapper: (_WeekPoint p, _) => p.score,
          borderColor: const Color(0xFF2F6F7C),
          borderWidth: 2.5,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF2F6F7C).withOpacity(0.38),
              const Color(0xFF2F6F7C).withOpacity(0.05),
            ],
            stops: const [0.0, 0.85],
          ),
          markerSettings: const MarkerSettings(
            isVisible: true,
            height: 7,
            width: 7,
            borderWidth: 2,
            borderColor: Color(0xFF2F6F7C),
            color: Colors.white,
          ),
        ),
      ],

      // 선택한 날짜 포인트를 시각적으로 더 강조하고 싶으면
      // pointColorMapper 등을 써야 하는데 AreaSeries는 개별 포인트 색 변경이 제한적이라
      // 현재는 마커로만 통일했습니다.
    );
  }
}

class _GazeChart extends StatelessWidget {
  final List<_XY> points;
  const _GazeChart({required this.points});

  @override
  Widget build(BuildContext context) {
    return SfCartesianChart(
      margin: EdgeInsets.zero,
      plotAreaBorderWidth: 0,
      primaryXAxis: NumericAxis(
        isVisible: false,
        majorGridLines: const MajorGridLines(width: 0),
        axisLine: const AxisLine(width: 0),
      ),
      primaryYAxis: NumericAxis(
        minimum: -1.2,
        maximum: 1.2,
        interval: 0.5,
        axisLine: const AxisLine(width: 0),
        majorTickLines: const MajorTickLines(size: 0),
        labelStyle: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: Color(0xFF6B7B80),
        ),
        majorGridLines: const MajorGridLines(width: 1, color: Color(0xFFE6EEF1)),
      ),
      series: <CartesianSeries<_XY, double>>[
        LineSeries<_XY, double>(
          dataSource: points,
          xValueMapper: (_XY p, _) => p.x,
          yValueMapper: (_XY p, _) => p.y,
          width: 2,
          color: const Color(0xFF6F7BFF),
        ),
      ],
    );
  }
}

class _DayResult {
  final DateTime date;
  final int score;
  final int accuracy;

  const _DayResult(this.date, {required this.score, required this.accuracy});
}

class _WeekPoint {
  final String label; // "3/2" 같은 문자열
  final double score;
  final bool isSelected;

  const _WeekPoint(this.label, this.score, {required this.isSelected});
}

class _XY {
  final double x;
  final double y;
  const _XY(this.x, this.y);
}
