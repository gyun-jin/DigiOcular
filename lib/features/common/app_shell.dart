import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../../core/auth/auth_state.dart';
import '../../theme/app_spacing.dart';

import '../home/widgets/app_drawer.dart';
import '../home/widgets/side_nav.dart';
import '../stats/stats_types.dart';

class AppShell extends StatelessWidget {
  final String userName;

  final DrawerItem drawerSelected;
  final void Function(DrawerItem item) onDrawerTap;

  final NavItem sideSelected;
  final void Function(NavItem item) onSideNavTap;

  final bool statsExpanded;
  final StatsTab statsTab;
  final void Function(bool expanded) onStatsExpandedChanged;
  final void Function(StatsTab tab) onStatsTabTap;

  final Widget mobileBody;
  final Widget wideBody;

  const AppShell({
    super.key,
    required this.userName,
    required this.drawerSelected,
    required this.onDrawerTap,
    required this.sideSelected,
    required this.onSideNavTap,
    required this.statsExpanded,
    required this.statsTab,
    required this.onStatsExpandedChanged,
    required this.onStatsTabTap,
    required this.mobileBody,
    required this.wideBody,
  });

  bool _isStatsChild(DrawerItem item) {
    return item == DrawerItem.statsAll ||
        item == DrawerItem.statsTracking ||
        item == DrawerItem.statsJump ||
        item == DrawerItem.statsFixation;
  }

  StatsTab _toStatsTab(DrawerItem item) {
    if (item == DrawerItem.statsTracking) return StatsTab.tracking;
    if (item == DrawerItem.statsJump) return StatsTab.jump;
    if (item == DrawerItem.statsFixation) return StatsTab.fixation;
    return StatsTab.all;
  }

  void _handleDrawerTap(BuildContext context, DrawerItem item) {
    final auth = AuthScope.of(context);

    if (item == DrawerItem.home) {
      Navigator.pushNamedAndRemoveUntil(context, '/home', (r) => false);
      return;
    }

    if (item == DrawerItem.ranking) {
      Navigator.pushNamedAndRemoveUntil(context, '/ranking', (r) => false);
      return;
    }

    if (item == DrawerItem.test) {
      Navigator.pushNamedAndRemoveUntil(context, '/test', (r) => false);
      return;
    }

    if (item == DrawerItem.logout) {
      auth.logout();
      Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false);
      return;
    }

    if (item == DrawerItem.stats) {
      Navigator.pushNamedAndRemoveUntil(context, '/stats', (r) => false);
      return;
    }

    if (_isStatsChild(item)) {
      final target = _toStatsTab(item);
      final routeName = ModalRoute.of(context)?.settings.name;
      final isOnStats = routeName == '/stats';

      if (isOnStats) {
        onStatsTabTap(target);
        return;
      }

      Navigator.pushNamedAndRemoveUntil(
        context,
        '/stats',
            (r) => false,
        arguments: target,
      );
      return;
    }

    onDrawerTap(item);
  }

  void _handleSideNavTap(BuildContext context, NavItem item) {
    final auth = AuthScope.of(context);

    if (item == NavItem.home) {
      Navigator.pushNamedAndRemoveUntil(context, '/home', (r) => false);
      return;
    }

    if (item == NavItem.stats) {
      Navigator.pushNamedAndRemoveUntil(context, '/stats', (r) => false);
      return;
    }

    if (item == NavItem.ranking) {
      Navigator.pushNamedAndRemoveUntil(context, '/ranking', (r) => false);
      return;
    }

    if (item == NavItem.logout) {
      auth.logout();
      Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false);
      return;
    }

    onSideNavTap(item);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        const designWidth = 1440.0;
        const designHeight = 1024.0;
        const sidePanelWidth = 200.0;
        const panelGap = 16.0;

        final useDesktopShell = kIsWeb || c.maxWidth >= 1024;

        if (!useDesktopShell) {
          return Scaffold(
            backgroundColor: const Color(0xFFD1E4E8),

            drawer: AppDrawer(
              userName: userName,
              selected: drawerSelected,
              onTap: (item) {
                Navigator.pop(context);
                _handleDrawerTap(context, item);
              },
            ),

            appBar: PreferredSize(
              preferredSize: const Size.fromHeight(72),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pagePadding),
                  child: Row(
                    children: [
                      Builder(
                        builder: (context) => InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Scaffold.of(context).openDrawer(),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Icon(
                              Icons.menu_rounded,
                              size: 26,
                              color: Color(0xFF203137),
                            ),
                          ),
                        ),
                      ),

                      const Spacer(),

                      Padding(
                        // 여기 값(왼쪽)을 키우면 프로필/이름이 "더 안쪽"으로 들어갑니다.
                        padding: const EdgeInsets.only(right: 2),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              radius: 18,
                              backgroundColor: Color(0xFFDDEFF1),
                              child: Icon(
                                Icons.person_rounded,
                                size: 20,
                                color: Color(0xFF2F6F7C),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              userName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF203137),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            body: SafeArea(
              top: false,
              child: mobileBody,
            ),
          );
        }
        return Scaffold(
          backgroundColor: const Color(0xFFD1E4E8),
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: designWidth,
                  child: SingleChildScrollView(
                    child: SizedBox(
                      width: designWidth,
                      height: designHeight,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pagePadding),
                        child: Row(
                          children: [
                            SizedBox(
                              width: sidePanelWidth,
                              height: designHeight,
                              child: SingleChildScrollView(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(minHeight: designHeight),
                                  child: SideNav(
                                    compact: false,
                                    selected: sideSelected,
                                    userName: userName,
                                    onTap: (item) => _handleSideNavTap(context, item),
                                    fillHeight: false,

                                    statsExpanded: statsExpanded,
                                    statsTab: statsTab,
                                    onStatsExpandedChanged: onStatsExpandedChanged,
                                    onStatsTabTap: (t) {
                                      final routeName = ModalRoute.of(context)?.settings.name;
                                      final isOnStats = routeName == '/stats';

                                      if (isOnStats) {
                                        onStatsTabTap(t);
                                        return;
                                      }

                                      Navigator.pushNamedAndRemoveUntil(
                                        context,
                                        '/stats',
                                        (r) => false,
                                        arguments: t,
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: panelGap),
                            Expanded(child: wideBody),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
