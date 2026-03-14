import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../theme/app_colors.dart';
import '../ranking_types.dart';

class RankingListPage extends StatefulWidget {
  final RankingTab tab;
  const RankingListPage({super.key, required this.tab});

  @override
  State<RankingListPage> createState() => _RankingListPageState();
}

class _RankingListPageState extends State<RankingListPage> {
  bool _isLoading = true;
  List<_RankRow> _allRanks = [];
  _RankRow? _myRank;

  @override
  void initState() {
    super.initState();
    _fetchRankings();
  }

  @override
  void didUpdateWidget(covariant RankingListPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tab != widget.tab) {
      _fetchRankings();
    }
  }

  String _getGameName() {
    switch (widget.tab) {
      case RankingTab.saccadeMole: return 'SaccadeMole';
      case RankingTab.eyeGo: return 'EyeGo';
      case RankingTab.fruitsOrBoom: return 'FruitsOrBoom';
      case RankingTab.tailBreaker: return 'TailBreaker';
      case RankingTab.iRhythm: return 'I-Rhythm';
    }
  }

  Future<void> _fetchRankings() async {
    setState(() => _isLoading = true);

    try {
      final String gameName = _getGameName();
      final currentUid = FirebaseAuth.instance.currentUser?.uid;

      // 전체 데이터를 뒤지지 않고, Rankings 컬렉션에서 해당 게임의 TopScores만 가져옴.
      // 상위 50개만 가져오도록 limit 검.
      final snap = await FirebaseFirestore.instance
          .collection('Rankings')
          .doc(gameName)
          .collection('TopScores')
          .orderBy('total_score', descending: true)
          .limit(50)
          .get();

      List<_RankRow> fetchedRanks = [];
      int currentRank = 1;
      _RankRow? myCurrentRank;

      for (var doc in snap.docs) {
        final data = doc.data();
        final uid = doc.id;

        final score = (data['total_score'] as num?)?.toInt() ?? 0;

        String dateStr = '-';
        if (data['date'] is Timestamp) {
          final playDate = (data['date'] as Timestamp).toDate();
          dateStr = '${playDate.year}.${playDate.month.toString().padLeft(2, '0')}.${playDate.day.toString().padLeft(2, '0')}';
        } else {
          dateStr = data['date'].toString();
        }

        final nickname = data['nickname'];
        final age = data['age'] ?? '-';

        final row = _RankRow(
          rank: currentRank,
          uid: uid,
          nickname: nickname,
          age: age,
          date: dateStr,
          score: score,
        );

        fetchedRanks.add(row);

        if (uid == currentUid) {
          myCurrentRank = row;
        }
        currentRank++;
      }

      //  만약 상위 50명 안에 없다면, 해당 사용자 등수만 따로 한번 더 조회


      setState(() {
        _allRanks = fetchedRanks;
        _myRank = myCurrentRank;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("랭킹 불러오기 실패: $e");
      setState(() => _isLoading = false);
    }
  }


  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _getGameName(),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF203137)),
          ),
          const SizedBox(height: 16),

          // 1. 나의 랭킹 섹션
          const Text('나의 등수', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.primary)),
          const SizedBox(height: 8),
          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else if (_myRank != null)
            _RankRowCard(row: _myRank!, isMyRank: true)
          else
            Container(
              padding: const EdgeInsets.all(16),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: const Color(0xFFF4F7F9), borderRadius: BorderRadius.circular(12)),
              child: const Text('현재 게임의 플레이 기록이 없습니다.', style: TextStyle(color: Color(0xFF6B7B80), fontWeight: FontWeight.bold)),
            ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1, color: Color(0xFFE6EEF1)),
          ),

          // 2. 전체 랭킹 섹션
          const Text('전체 랭킹', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF6B7B80))),
          const SizedBox(height: 8),
          _TableHeader(),
          const SizedBox(height: 6),

          if (_isLoading)
            const SizedBox(height: 100, child: Center(child: CircularProgressIndicator()))
          else if (_allRanks.isEmpty)
            const SizedBox(height: 100, child: Center(child: Text('등록된 랭킹 기록이 없습니다.')))
          else
            ListView.separated(
              itemCount: _allRanks.length,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) => _RankRowCard(row: _allRanks[i], isMyRank: false),
            ),
        ],
      ),
    );
  }
  }
class _TableHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const headerStyle = TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF6B7B80));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: const Color(0xFFF4F7F9), borderRadius: BorderRadius.circular(10)),
      child: const Row(
        children: [
          SizedBox(width: 32, child: Align(alignment: Alignment.center, child: Text('등수', style: headerStyle))),
          SizedBox(width: 16),
          Expanded(flex: 4, child: Align(alignment: Alignment.centerLeft, child: Text('닉네임', style: headerStyle))),
          Expanded(flex: 2, child: Align(alignment: Alignment.center, child: Text('나이대', style: headerStyle))),
          Expanded(flex: 3, child: Align(alignment: Alignment.center, child: Text('날짜', style: headerStyle))),
          Expanded(flex: 2, child: Align(alignment: Alignment.centerRight, child: Text('점수', style: headerStyle))),
        ],
      ),
    );
  }
}

// 2. 리스트 데이터 (헤더와 똑같은 비율 적용)
class _RankRowCard extends StatelessWidget {
  final _RankRow row;
  final bool isMyRank;
  const _RankRowCard({required this.row, required this.isMyRank});

  @override
  Widget build(BuildContext context) {
    final isTop3 = row.rank <= 3;

    final bgColor = isMyRank ? AppColors.primary : Colors.white;
    final txtColor = isMyRank ? Colors.white : const Color(0xFF203137);
    final subTxtColor = isMyRank ? Colors.white70 : const Color(0xFF6B7B80);
    final highlightColor = isMyRank ? Colors.white : AppColors.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: isMyRank ? null : Border.all(color: const Color(0xFFE6EEF1)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Align(
              alignment: Alignment.center,
              child: Text('${row.rank}', style: TextStyle(fontWeight: FontWeight.w900, color: isTop3 ? highlightColor : txtColor)),
            ),
          ),
          const SizedBox(width: 16),
          // 헤더와 동일한 flex 적용
          Expanded(
            flex: 4,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(row.nickname, style: TextStyle(fontWeight: FontWeight.w800, color: txtColor), overflow: TextOverflow.ellipsis),
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.center,
              child: Text(row.age, style: TextStyle(fontWeight: FontWeight.w800, color: subTxtColor)),
            ),
          ),
          Expanded(
            flex: 3,
            child: Align(
              alignment: Alignment.center,
              child: Text(row.date, style: TextStyle(fontWeight: FontWeight.w800, color: subTxtColor)),
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerRight,
              child: Text('${row.score}', style: TextStyle(fontWeight: FontWeight.w900, color: highlightColor)),
            ),
          ),
        ],
      ),
    );
  }
}

class _RankRow {
  final int rank;
  final String uid;
  final String nickname;
  final String age;
  final String date;
  final int score;

  const _RankRow({
    required this.rank,
    required this.uid,
    required this.nickname,
    required this.age,
    required this.date,
    required this.score,
  });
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
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}
