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
  RankingTab _tab = RankingTab.tracking;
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
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE9F0F2),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _TabChip(
            label: '추적',
            selected: tab == RankingTab.tracking,
            onTap: () => onChanged(RankingTab.tracking),
          ),
          _TabChip(
            label: '도약',
            selected: tab == RankingTab.jump,
            onTap: () => onChanged(RankingTab.jump),
          ),
          _TabChip(
            label: '주시',
            selected: tab == RankingTab.fixation,
            onTap: () => onChanged(RankingTab.fixation),
          ),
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
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: selected ? const Color(0xFF203137) : const Color(0xFF6B7B80),
            ),
          ),
        ),
      ),
    );
  }
}
