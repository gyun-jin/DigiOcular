import 'package:flutter/material.dart';

import '../../core/auth/auth_state.dart';
import '../../theme/app_spacing.dart';

import '../common/app_shell.dart';
import '../home/widgets/app_drawer.dart';
import '../home/widgets/side_nav.dart';

import 'stats_types.dart';
import 'pages/stats_all_page.dart';
import 'pages/stats_tracking_page.dart';
import 'pages/stats_jump_page.dart';
import 'pages/stats_fixation_page.dart';

class StatsPage extends StatefulWidget {
  const StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  bool _expanded = true;
  StatsTab _tab = StatsTab.all;
  bool _appliedArg = false;

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final userName = auth.userName ?? '이름';

    final arg = ModalRoute.of(context)?.settings.arguments;
    if (!_appliedArg && arg is StatsTab) {
      _tab = arg;
      _appliedArg = true;
    }

    final drawerSelected = _tab == StatsTab.all
        ? DrawerItem.statsAll
        : _tab == StatsTab.tracking
        ? DrawerItem.statsTracking
        : _tab == StatsTab.jump
        ? DrawerItem.statsJump
        : DrawerItem.statsFixation;

    return AppShell(
      userName: userName,

      drawerSelected: drawerSelected,
      onDrawerTap: (_) {},

      sideSelected: NavItem.stats,
      onSideNavTap: (_) {},

      statsExpanded: _expanded,
      statsTab: _tab,
      onStatsExpandedChanged: (v) => setState(() => _expanded = v),
      onStatsTabTap: (t) => setState(() => _tab = t),

      mobileBody: _buildMobileBody(),
      wideBody: _buildWideBody(),
    );
  }

  Widget _buildMobileBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.pagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _tabTitle(_tab),
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          _tabBody(),
        ],
      ),
    );
  }

  Widget _buildWideBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.pagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _tabTitle(_tab),
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          _tabBody(),
        ],
      ),
    );
  }

  Widget _tabBody() {
    switch (_tab) {
      case StatsTab.all:
        return const StatsAllPage();
      case StatsTab.tracking:
        return const StatsTrackingPage();
      case StatsTab.jump:
        return const StatsJumpPage();
      case StatsTab.fixation:
        return const StatsFixationPage();;
    }
  }

  String _tabTitle(StatsTab tab) {
    switch (tab) {
      case StatsTab.all:
        return '전체';
      case StatsTab.tracking:
        return '추적';
      case StatsTab.jump:
        return '도약';
      case StatsTab.fixation:
        return '고정';
    }
  }
}

class _Placeholder extends StatelessWidget {
  final String title;
  const _Placeholder({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
      ),
    );
  }
}
