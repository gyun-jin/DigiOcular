import 'package:flutter/material.dart';

import '../../core/auth/auth_state.dart';
import '../../theme/app_spacing.dart';

import '../common/app_shell.dart';
import '../home/widgets/app_drawer.dart';
import '../home/widgets/side_nav.dart';
import '../stats/stats_types.dart';

import 'ranking_types.dart';
import 'pages/ranking_list_page.dart';

class RankingPage extends StatefulWidget {
  const RankingPage({super.key});

  @override
  State<RankingPage> createState() => _RankingPageState();
}

class _RankingPageState extends State<RankingPage> {
  RankingTab _tab = RankingTab.saccadeMole;
  bool _statsExpanded = false;
  StatsTab _statsTab = StatsTab.all;

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final userName = auth.userName ?? '이름';

    return AppShell(
      userName: userName,

      drawerSelected: DrawerItem.ranking,
      onDrawerTap: (_) {},

      sideSelected: NavItem.ranking,
      onSideNavTap: (_) {},

      // 랭킹 화면에서는 통계 상태가 의미 없으니 더미
      statsExpanded: _statsExpanded,
      statsTab: _statsTab,
      onStatsExpandedChanged: (v) => setState(() => _statsExpanded = v),
      onStatsTabTap: (t) => setState(() => _statsTab = t),

      mobileBody: _buildBody(),
      wideBody: _buildBody(),
    );
  }

  Widget _buildBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.pagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '랭킹',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          _RankingTabs(
            tab: _tab,
            onChanged: (t) => setState(() => _tab = t),
          ),
          const SizedBox(height: 12),
          RankingListPage(tab: _tab),
        ],
      ),
    );
  }
}

class _RankingTabs extends StatelessWidget {
  final RankingTab tab;
  final ValueChanged<RankingTab> onChanged;

  const _RankingTabs({
    required this.tab,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE9F0F2),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _TabChip(label: 'Saccade\nMole', selected: tab == RankingTab.saccadeMole, onTap: () => onChanged(RankingTab.saccadeMole)),
          _TabChip(label: 'EyeGo', selected: tab == RankingTab.eyeGo, onTap: () => onChanged(RankingTab.eyeGo)),
          _TabChip(label: 'Fruits\nOrBoom', selected: tab == RankingTab.fruitsOrBoom, onTap: () => onChanged(RankingTab.fruitsOrBoom)),
          _TabChip(label: 'Tail\nBreaker', selected: tab == RankingTab.tailBreaker, onTap: () => onChanged(RankingTab.tailBreaker)),
          _TabChip(label: 'I-Rhythm', selected: tab == RankingTab.iRhythm, onTap: () => onChanged(RankingTab.iRhythm)),
        ],
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: selected ? const Color(0xFF203137) : const Color(0xFF6B7B80),
              height: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}
