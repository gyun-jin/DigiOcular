import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../theme/app_spacing.dart';
import '../widgets/score_graph_card_sf.dart';

class GameStat {
  final String title;
  final double myAvg;
  final double peerAvg;
  final double maxScore;

  GameStat({
    required this.title,
    required this.myAvg,
    required this.peerAvg,
    required this.maxScore,
  });
}

class StatsAllPage extends StatefulWidget {
  const StatsAllPage({super.key});

  @override
  State<StatsAllPage> createState() => _StatsAllPageState();
}

class _StatsAllPageState extends State<StatsAllPage> {
  bool _isLoading = true;
  List<GameStat> _gameStats = [];

  // 게임별 설정 매핑 (게임명, 불러올 지표 이름)
  final List<Map<String, String>> _gameConfigs = [
    {'id': 'SaccadeMole', 'title': 'SaccadeMole', 'metric': 'total_score'},
    {'id': 'EyeGo', 'title': 'EyeGo', 'metric': 'total_score'},
    {'id': 'FruitsOrBoom', 'title': 'FruitsOrBoom', 'metric': 'total_score'},
    {'id': 'RhythmGame', 'title': 'RhythmGame', 'metric': 'total_score'},
    {'id': 'TailBreaker', 'title': 'TailBreaker', 'metric': 'total_score'},
  ];

  @override
  void initState() {
    super.initState();
    _fetchGameStats();
  }

  Future<void> _fetchGameStats() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      // 1. 파이어베이스에서 내 SessionResult 데이터 모두 가져오기
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('SessionResult')
          .get();

      if (!mounted) return;
      // 2. 게임별로 점수 데이터 분류하기
      Map<String, List<double>> groupedScores = {};

      for (var doc in snap.docs) {
        final data = doc.data();
        final String? gameType = data['game_type'];
        final Map<String, dynamic>? extraMetrics = data['extra_metrics'];

        if (gameType != null && extraMetrics != null) {
          // 현재 데이터의 게임 타입이 설정 목록에 있는지 확인
          final config = _gameConfigs.where((c) => c['id'] == gameType).firstOrNull;
          if (config != null) {
            final metricKey = config['metric']!;
            // extra_metrics에서 점수 꺼내기 (null 대비)
            final scoreVal = extraMetrics[metricKey];
            if (scoreVal != null) {
              // double로 안전하게 변환 후 리스트에 추가
              groupedScores.putIfAbsent(gameType, () => []).add((scoreVal as num).toDouble());
            }
          }
        }
      }

      // 3. 분류된 점수로 게임별 평균 및 통계 계산하기
      List<GameStat> calculatedStats = [];

      for (var config in _gameConfigs) {
        final gameId = config['id']!;
        final title = config['title']!;
        final scores = groupedScores[gameId] ?? [];

        double myAvg = 0.0;
        double maxScore = 100.0;

        if (scores.isNotEmpty) {
          myAvg = scores.reduce((a, b) => a + b) / scores.length;

          if (gameId == 'TailBreaker') {
            // TailBreaker: 0 ~ 1.0 기준, 소수점 둘째 자리까지 표시 (셋째 자리 버림)
            maxScore = 1.0;
            // 문자열 변환 트릭을 이용해 소수점 둘째자리까지 자름
            myAvg = double.parse(myAvg.toStringAsFixed(2));
          } else {
            // 다른 게임들: 내 최고 점수가 100점을 넘으면, 최대 점수 기준을 거기에 맞게 유동적으로 확장
            double maxRecord = scores.reduce(max);
            if (maxRecord > 100.0) {
              // 123점 -> 130점 단위로 예쁘게 올림 처리
              maxScore = (maxRecord / 10).ceil() * 10.0;
            }
            // 소수점 첫째 자리까지만 깔끔하게 표시
            myAvg = double.parse(myAvg.toStringAsFixed(1));
          }
        } else {
          // 플레이 기록이 없는 경우 TailBreaker만 maxScore 1.0으로 세팅
          if (gameId == 'TailBreaker') maxScore = 1.0;
        }

        // ⚠️ [참고] 비슷한 나이대 평균 (peerAvg)은 DB 전체를 뒤져야 하므로
        // 클라이언트에서 계산하면 부하가 심합니다. 일단은 임시 데이터로 넣었습니다.
        // 추후 Cloud Functions 같은 백엔드에서 미리 계산된 값을 가져오시는 것을 권장합니다.
        double dummyPeerAvg = gameId == 'TailBreaker' ? 0.65 : 60.0;

        calculatedStats.add(GameStat(
          title: title,
          myAvg: myAvg,
          peerAvg: dummyPeerAvg,
          maxScore: maxScore,
        ));
      }

      // 화면 업데이트
      if (mounted) {
        setState(() {
          _gameStats = calculatedStats;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("통계 불러오기 에러: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // 로딩 중일 때 표시할 화면
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // 기록이 없을 때 예외 처리 (선택 사항)
    if (_gameStats.isEmpty) {
      return const Center(child: Text('아직 플레이한 기록이 없습니다.'));
    }

    return LayoutBuilder(
      builder: (context, c) {
        // 화면 너비에 따라 1열 또는 2열 배치
        final cols = c.maxWidth >= 1100 ? 2 : 1;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: AppSpacing.gap,
            mainAxisSpacing: AppSpacing.gap,
            // 게임 카드 높이
            mainAxisExtent: cols == 1 ? 200 : 220,
          ),
          itemCount: _gameStats.length, // 5개 (위에서 설정한 게임 수)
          itemBuilder: (context, i) {
            final stat = _gameStats[i];

            return ScoreGraphCardSf(
              title: stat.title,
              myAvg: stat.myAvg,
              peerAvg: stat.peerAvg,
              // 본래 코드에 score와 myAvg가 나뉘어 있었는데,
              // '평균 점수'를 나타내는 페이지이므로 두 곳 모두 평균값을 넣었습니다.
              score: stat.myAvg,
              maxScore: stat.maxScore,
            );
          },
        );
      },
    );
  }
}
