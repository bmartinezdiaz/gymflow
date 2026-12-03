import 'package:flutter/material.dart';

import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/metrics_screen.dart';
import 'screens/progress_screen.dart';
import 'screens/sync_settings_screen.dart';
import 'state/gym_store.dart';
import 'theme/app_theme.dart';
import 'widgets/rest_timer_banner.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GymFlowApp());
}

class GymFlowApp extends StatefulWidget {
  const GymFlowApp({super.key});

  @override
  State<GymFlowApp> createState() => _GymFlowAppState();
}

class _GymFlowAppState extends State<GymFlowApp> {
  final GymStore _store = GymStore();

  @override
  void initState() {
    super.initState();
    _store.init();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GymFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme(),
      home: _MobileShellWrapper(
        child: _MainScaffold(store: _store),
      ),
    );
  }
}

/// Keeps the PWA edge-to-edge on mobile phones and elegantly centered like a
/// sleek phone app on wide desktop browsers.
class _MobileShellWrapper extends StatelessWidget {
  final Widget child;
  const _MobileShellWrapper({required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= 560) return child;
        return Container(
          color: const Color(0xFF06080C),
          alignment: Alignment.center,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 480),
            decoration: const BoxDecoration(
              border: Border.symmetric(
                vertical: BorderSide(color: AppColors.border, width: 1),
              ),
            ),
            child: child,
          ),
        );
      },
    );
  }
}

class _MainScaffold extends StatefulWidget {
  final GymStore store;
  const _MainScaffold({required this.store});

  @override
  State<_MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<_MainScaffold> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        if (!widget.store.initialized) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }

        if (!widget.store.isAuthenticated) {
          return AuthScreen(store: widget.store);
        }

        final pages = [
          HomeScreen(
            store: widget.store,
            onOpenSyncTab: () => setState(() => _index = 3),
          ),
          ProgressScreen(store: widget.store),
          MetricsScreen(store: widget.store),
          SyncSettingsScreen(store: widget.store),
        ];

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Expanded(child: pages[_index]),
                RestTimerBanner(store: widget.store),
              ],
            ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.fitness_center_outlined),
                selectedIcon: Icon(Icons.fitness_center_rounded),
                label: 'Entrenar',
              ),
              const NavigationDestination(
                icon: Icon(Icons.show_chart_rounded),
                selectedIcon: Icon(Icons.auto_graph_rounded),
                label: 'Progreso',
              ),
              const NavigationDestination(
                icon: Icon(Icons.monitor_weight_outlined),
                selectedIcon: Icon(Icons.monitor_weight_rounded),
                label: 'Medidas',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: widget.store.pendingSyncCount > 0,
                  backgroundColor: AppColors.amber,
                  label: Text('${widget.store.pendingSyncCount}'),
                  child: const Icon(Icons.cloud_outlined),
                ),
                selectedIcon: const Icon(Icons.cloud_done_rounded),
                label: 'Google Sync',
              ),
            ],
          ),
        );
      },
    );
  }
}
