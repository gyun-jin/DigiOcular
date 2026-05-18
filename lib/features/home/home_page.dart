import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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

  // 파이어베이스에서 불러오는 중인지 확인하는 상태값
  bool _isLoading = false;

  DateTime _dKey(DateTime d) => DateTime(d.year, d.month, d.day);

  // 하드코딩이 아닌 빈 Map으로 시작합니다.
  Map<DateTime, List<PlayRow>> _playByDate = {};

  List<PlayRow> get _todayPlays => _playByDate[_dKey(_selectedDate)] ?? const [];

  @override
  void initState() {
    super.initState();
    // 앱이 처음 켜질 때 현재 달의 데이터를 파이어베이스에서 불러옵니다.
    _fetchCalendarData(_focusedMonth);
  }

  // ⭐️ 파이어베이스에서 해당 '월(Month)'의 데이터를 가져오는 함수
  Future<void> _fetchCalendarData(DateTime month) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      // 해당 달의 1일과 마지막 날 계산
      final startOfMonth = DateTime(month.year, month.month, 1);
      final endOfMonth = DateTime(month.year, month.month + 1, 0, 23, 59, 59);

      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('SessionResult')
          .where('play_date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
          .where('play_date', isLessThanOrEqualTo: Timestamp.fromDate(endOfMonth))
          .get();

      Map<DateTime, List<PlayRow>> fetchedData = {};

      for (var doc in snap.docs) {
        final data = doc.data();
        final playDate = (data['play_date'] as Timestamp?)?.toDate();
        if (playDate == null) continue;

        final dKey = _dKey(playDate);
        final gameType = data['game_type'] ?? 'Unknown';

        // 시간 포맷 (예: 14:05)
        final timeStr = '${playDate.hour.toString().padLeft(2, '0')}:${playDate.minute.toString().padLeft(2, '0')}';

        if (!fetchedData.containsKey(dKey)) {
          fetchedData[dKey] = [];
        }

        fetchedData[dKey]!.add(PlayRow(
          title: '[$gameType]',
          timeRange: timeStr,
        ));
      }

      if (mounted) {
        setState(() {
          _playByDate = fetchedData;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("달력 데이터 불러오기 에러: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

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
    // 로딩 중일 때 시각적인 표시를 원한다면 CalendarCard 내부를 수정할 수도 있지만,
    // 여기서는 기본적으로 달력이 그대로 보이게 둡니다.
    return CalendarCard(
      focusedMonth: _focusedMonth,
      selectedDate: _selectedDate,
      todayPlays: _todayPlays,
      onPrevMonth: () {
        setState(() {
          _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1, 1);
        });
        // 달이 바뀔 때마다 파이어베이스에서 새로 불러옵니다.
        _fetchCalendarData(_focusedMonth);
      },
      onNextMonth: () {
        setState(() {
          _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 1);
        });
        // 달이 바뀔 때마다 파이어베이스에서 새로 불러옵니다.
        _fetchCalendarData(_focusedMonth);
      },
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