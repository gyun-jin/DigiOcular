import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../ranking_types.dart';

class RankingListPage extends StatelessWidget {
  final RankingTab tab;
  const RankingListPage({super.key, required this.tab});

  @override
  Widget build(BuildContext context) {
    final title = switch (tab) {
      RankingTab.tracking => '리듬 맞추기',
      RankingTab.jump => '도약 게임',
      RankingTab.fixation => '주시 게임',
    };

    final rows = _dummyRows();

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Color(0xFF203137),
            ),
          ),
          const SizedBox(height: 10),

          // 헤더
          _TableHeader(),

          const SizedBox(height: 6),

          // 리스트(모바일에서는 표를 그대로 다 넣기보다 "행 카드 느낌"이 더 보기 좋음)
          ListView.separated(
            itemCount: rows.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) => _RankRowCard(row: rows[i]),
          ),
        ],
      ),
    );
  }

  List<_RankRow> _dummyRows() {
    return List.generate(12, (i) {
      final rank = i + 1;
      return _RankRow(
        rank: rank,
        nickname: 'nickname',
        age: '60대',
        date: '2025.03.18',
        score: 140,
      );
    });
  }
}

class _TableHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const headerStyle = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w900,
      color: Color(0xFF6B7B80),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7F9),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        children: [
          SizedBox(
            width: 32,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('등수', style: headerStyle),
            ),
          ),
          SizedBox(width: 10),

          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('닉네임', style: headerStyle),
            ),
          ),

          SizedBox(
            width: 54,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('나이대', style: headerStyle),
            ),
          ),

          SizedBox(
            width: 78,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('날짜', style: headerStyle),
            ),
          ),

          SizedBox(
            width: 46,
            child: Align(
              alignment: Alignment.centerRight,
              child: Text('점수', style: headerStyle),
            ),
          ),
        ],
      ),
    );
  }
}



class _RankRowCard extends StatelessWidget {
  final _RankRow row;
  const _RankRowCard({required this.row});

  @override
  Widget build(BuildContext context) {
    final isTop3 = row.rank <= 3;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE6EEF1)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              '${row.rank}',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: isTop3 ? AppColors.primary : const Color(0xFF203137),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              row.nickname,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFF203137),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: 54,
            child: Text(
              row.age,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFF6B7B80),
              ),
            ),
          ),
          SizedBox(
            width: 78,
            child: Text(
              row.date,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFF6B7B80),
              ),
            ),
          ),
          SizedBox(
            width: 46,
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${row.score}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RankRow {
  final int rank;
  final String nickname;
  final String age;
  final String date;
  final int score;

  const _RankRow({
    required this.rank,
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
