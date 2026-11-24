import 'package:flutter/material.dart';
import 'package:founder_os/presentation/common/app_bottom_nav.dart';
import 'package:founder_os/presentation/ideas/capture_sheet.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:go_router/go_router.dart';

/// Sekmeli kabuk: içerik ve üstünde yüzen alt gezinme.
class HomeShell extends StatelessWidget {
  const HomeShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: navigationShell),
          Positioned(
            left: AppSpacing.navInset,
            right: AppSpacing.navInset,
            bottom: AppSpacing.navBottom + MediaQuery.paddingOf(context).bottom,
            child: AppBottomNav(
              currentIndex: navigationShell.currentIndex,
              onSelect: (index) => navigationShell.goBranch(
                index,
                initialLocation: index == navigationShell.currentIndex,
              ),
              onCapture: () => showCaptureSheet(context),
            ),
          ),
        ],
      ),
    );
  }
}
