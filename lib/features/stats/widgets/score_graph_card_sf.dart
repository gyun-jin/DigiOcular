import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

import '../../../theme/app_colors.dart';

class ScoreGraphCardSf extends StatelessWidget {
  final String title;
  final double myAvg;   // 0~100
  final double peerAvg; // 0~100
  final double score;
  final double maxScore;
  final VoidCallback? onTap;

  const ScoreGraphCardSf({
    super.key,
    required this.title,
    required this.myAvg,
    required this.peerAvg,
    required this.score,
    required this.maxScore,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final data = <_BarPoint>[
      _BarPoint('나의 평균', myAvg, const Color(0xFF2F6F7C)),
      _BarPoint('비슷한 나이대의 평균', peerAvg, const Color(0xFFD8D8D8)),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: Color(0xFF203137),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(10),
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: Color(0xFF7A8B90),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          Row(
            children: const [
              _LegendDot(color: Color(0xFF2F6F7C), label: '나의 평균'),
              SizedBox(width: 14),
              _LegendDot(color: Color(0xFFD8D8D8), label: '비슷한 나이대의 평균'),
            ],
          ),
          const SizedBox(height: 10),

          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 6,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: _SfMiniBarChart(data: data, maxScore: maxScore),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: _ScoreBlock(score: score, maxScore: maxScore),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SfMiniBarChart extends StatelessWidget {
  final List<_BarPoint> data;
  final double maxScore;

  const _SfMiniBarChart({required this.data, required this.maxScore});

  @override
  Widget build(BuildContext context) {
    return SfCartesianChart(
      margin: EdgeInsets.zero,
      plotAreaBorderWidth: 0,
      isTransposed: true,

      // transposed일 때 안전하게: X는 카테고리, Y는 숫자
      primaryXAxis: CategoryAxis(
        isVisible: false,
        axisLine: const AxisLine(width: 0),
        majorTickLines: const MajorTickLines(size: 0),
        majorGridLines: const MajorGridLines(width: 0),
      ),

      primaryYAxis: NumericAxis(
        minimum: 0,
        maximum: maxScore,
        interval: maxScore / 4,
        opposedPosition: true, // 숫자 라벨 위쪽 느낌
        axisLine: const AxisLine(width: 0),
        majorTickLines: const MajorTickLines(size: 0),
        minorTickLines: const MinorTickLines(size: 0),
        labelStyle: const TextStyle(
          color: Color(0xFF7A8B90),
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
        majorGridLines: const MajorGridLines(
          width: 1,
          color: Color(0xFFD7E0E4),
          dashArray: <double>[3, 3],
        ),
      ),

      series: <CartesianSeries<_BarPoint, String>>[
        BarSeries<_BarPoint, String>(
          dataSource: data,
          xValueMapper: (_BarPoint p, _) => p.label, // 카테고리
          yValueMapper: (_BarPoint p, _) => p.value.clamp(0, maxScore), // 숫자
          pointColorMapper: (_BarPoint p, _) => p.color,
          borderRadius: const BorderRadius.all(Radius.circular(5)),
          width: 0.32,
          spacing: 0.22,
        ),
      ],
    );
  }
}


class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: Color(0xFF54656B),
          ),
        ),
      ],
    );
  }
}

class _ScoreBlock extends StatelessWidget {
  final double score;
  final double maxScore;
  const _ScoreBlock({required this.score, required this.maxScore});

  String _formatNumber(double val) {
    if (maxScore <= 1.0) return val.toStringAsFixed(2);
    return val.toInt().toString();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '$score',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 56,
                color: AppColors.primary,
                height: 1.0,
              ),
            ),
            const SizedBox(width: 6),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '/${_formatNumber(maxScore)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: Color(0xFF8B9AA0),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarPoint {
  final String label;
  final double value;
  final Color color;
  _BarPoint(this.label, this.value, this.color);
}

