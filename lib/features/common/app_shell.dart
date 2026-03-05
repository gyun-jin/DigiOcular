import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/auth/auth_state.dart';
import '../../theme/app_spacing.dart';

import '../home/widgets/app_drawer.dart';
import '../home/widgets/side_nav.dart';
import '../stats/stats_types.dart';

class AppShell extends StatefulWidget {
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

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final ScrollController _verticalController = ScrollController();
  final ScrollController _horizontalController = ScrollController();

  @override
  void dispose() {
    _verticalController.dispose();
    _horizontalController.dispose();
    super.dispose();
  }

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
        widget.onStatsTabTap(target);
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

    widget.onDrawerTap(item);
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

    widget.onSideNavTap(item);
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
              userName: widget.userName,
              selected: widget.drawerSelected,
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
                              widget.userName,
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
              child: widget.mobileBody,
            ),
          );
        }

        final viewportWidth = c.maxWidth;
        final viewportHeight = c.maxHeight;
        final stageWidth = viewportWidth > designWidth ? viewportWidth : designWidth;
        final stageHeight = designHeight;

        return Scaffold(
          backgroundColor: const Color(0xFFD1E4E8),
          body: SafeArea(
            child: RawScrollbar(
              controller: _verticalController,
              thumbVisibility: true,
              trackVisibility: true,
              scrollbarOrientation: ScrollbarOrientation.right,
              child: SingleChildScrollView(
                controller: _verticalController,
                child: RawScrollbar(
                  controller: _horizontalController,
                  thumbVisibility: true,
                  trackVisibility: true,
                  scrollbarOrientation: ScrollbarOrientation.bottom,
                  child: SingleChildScrollView(
                    controller: _horizontalController,
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: stageWidth,
                      height: stageHeight,
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: designWidth,
                          height: stageHeight,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pagePadding),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: sidePanelWidth,
                                  height: stageHeight,
                                  child: SideNav(
                                    compact: false,
                                    selected: widget.sideSelected,
                                    userName: widget.userName,
                                    onTap: (item) => _handleSideNavTap(context, item),
                                    fillHeight: true,
                                    statsExpanded: widget.statsExpanded,
                                    statsTab: widget.statsTab,
                                    onStatsExpandedChanged: widget.onStatsExpandedChanged,
                                    onStatsTabTap: (t) {
                                      final routeName = ModalRoute.of(context)?.settings.name;
                                      final isOnStats = routeName == '/stats';

                                      if (isOnStats) {
                                        widget.onStatsTabTap(t);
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
                                const SizedBox(width: panelGap),
                                Expanded(child: widget.wideBody),
                              ],
                            ),
                          ),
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
