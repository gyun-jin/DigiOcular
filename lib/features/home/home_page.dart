import 'package:flutter/material.dart';

import '../../core/auth/auth_state.dart';
import '../../theme/app_spacing.dart';

import '../common/app_shell.dart';
import '../stats/stats_types.dart';

import 'widgets/app_drawer.dart';
import 'widgets/calendar_card.dart';
import 'widgets/profile_card.dart';
import 'widgets/ranking_card.dart';
import 'widgets/side_nav.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  DateTime _focusedMonth = DateTime.now();
  DateTime _selectedDate = DateTime.now();

  bool _statsExpanded = false;
  StatsTab _statsTab = StatsTab.all;

  DateTime _dKey(DateTime d) => DateTime(d.year, d.month, d.day);

  late final Map<DateTime, List<PlayRow>> _playByDate = {
    _dKey(DateTime(2026, 3, 26)): const [
      PlayRow(title: '[Tracking]', timeRange: '09:00 - 12:30'),
      PlayRow(title: '[Focus]', timeRange: '19:00 - 19:20'),
    ],
  };

  List<PlayRow> get _todayPlays => _playByDate[_dKey(_selectedDate)] ?? const [];

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final userName = auth.userName ?? 'User';

    return AppShell(
      userName: userName,
      drawerSelected: DrawerItem.home,
      onDrawerTap: (_) {},
      sideSelected: NavItem.home,
      onSideNavTap: (_) {},
      statsExpanded: _statsExpanded,
      statsTab: _statsTab,
      onStatsExpandedChanged: (v) => setState(() => _statsExpanded = v),
      onStatsTabTap: (t) => setState(() => _statsTab = t),
      mobileBody: _buildMobileBody(userName),
      wideBody: _buildWideBody(userName),
    );
  }

  Widget _buildWideBody(String userName) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final useSingleColumn = constraints.maxWidth < 900;

        if (useSingleColumn) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.pagePadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.cardTopGap),
                  child: _calendarCard(),
                ),
                const SizedBox(height: 12),
                _rightColumn(userName),
              ],
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.only(top: AppSpacing.pagePadding),
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.cardTopGap),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 6,
                    child: _calendarCard(),
                  ),
                  const SizedBox(width: AppSpacing.gap),
                  Expanded(
                    flex: 4,
                    child: _rightColumn(userName),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMobileBody(String userName) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.pagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _calendarCard(),
          const SizedBox(height: 12),
          _rightColumn(userName),
        ],
      ),
    );
  }

  Widget _calendarCard() {
    return CalendarCard(
      focusedMonth: _focusedMonth,
      selectedDate: _selectedDate,
      todayPlays: _todayPlays,
      onPrevMonth: () => setState(() {
        _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1, 1);
      }),
      onNextMonth: () => setState(() {
        _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 1);
      }),
      onSelectDate: (d) => setState(() => _selectedDate = d),
    );
  }

  Widget _rightColumn(String userName) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileCard(
          userName: userName,
          gender: '여',
          age: '62세',
          height: '172cm',
          weight: '64kg',
        ),
        const SizedBox(height: 12),
        const RankingCard(
          tier: 'Silver',
          subtitle: '다음 등급까지 250점 남았어요.',
          progress: 0.58,
        ),
      ],
    );
  }
}
