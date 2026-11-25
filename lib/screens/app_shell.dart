import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../providers/navigation_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/setup_guide_dialog.dart';
import 'expenses/expenses_screen.dart';
import 'home_screen.dart';
import 'inventory/inventory_screen.dart';
import 'inventory/restock_suggestions_screen.dart';
import 'products/products_screen.dart';
import 'purchases/purchases_screen.dart';
import 'reports/reports_screen.dart';
import 'sales/customer_khata_screen.dart';
import 'sales/sales_screen.dart';
import 'settings/settings_screen.dart';
import 'wastage/wastage_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.clock = DateTime.now});

  @visibleForTesting
  final DateTime Function() clock;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  DateTime? _pausedTimestamp;
  bool _showFloatingNav = false;

  static const List<String> _titles = [
    AppStrings.navHome,
    AppStrings.navProducts,
    AppStrings.navSales,
    AppStrings.navPurchases,
    AppStrings.inventory,
    'Customer Khata (Udhaar)',
    'Restock & Suggestions',
    AppStrings.navWastage,
    AppStrings.navExpenses,
    'Reports',
    'Settings',
  ];

  static const List<Widget> _screens = [
    HomeScreen(),
    ProductsScreen(),
    SalesScreen(),
    PurchasesScreen(),
    InventoryScreen(),
    CustomerKhataScreen(),
    RestockSuggestionsScreen(),
    WastageScreen(),
    ExpensesScreen(),
    ReportsScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _pausedTimestamp = widget.clock();
      if (_showFloatingNav) {
        setState(() => _showFloatingNav = false);
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_showFloatingNav) {
        setState(() => _showFloatingNav = false);
      }
      if (_pausedTimestamp != null) {
        final elapsed = widget.clock().difference(_pausedTimestamp!);
        if (elapsed >= const Duration(minutes: 5)) {
          final navigation = context.read<NavigationProvider>();
          if (navigation.selectedIndex != 0) {
            navigation.selectTab(0);
          }
          if (mounted) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        }
        _pausedTimestamp = null;
      }
    }
  }

  void _showAboutDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('About Dukko'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/branding/logo.png',
              width: 96,
              height: 96,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.storefront,
                size: 96,
                color: AppTheme.primaryGreen,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Dukko - Offline Kirana Shop Management',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 6),
            const Text(
              'Version 1.0.0',
              style: TextStyle(color: AppTheme.textMuted),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _selectTab(NavigationProvider navigation, int index) {
    if (index >= 0 && index < _screens.length) {
      navigation.selectTab(index);
    }
    if (_showFloatingNav) {
      setState(() => _showFloatingNav = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final navigation = context.watch<NavigationProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final shopName = settingsProvider.settings.shopName.isNotEmpty
        ? settingsProvider.settings.shopName
        : AppStrings.appName;

    final int safeIndex =
        (navigation.selectedIndex >= 0 && navigation.selectedIndex < _screens.length)
            ? navigation.selectedIndex
            : 0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
          Navigator.of(context).pop();
          return;
        }

        if (_showFloatingNav) {
          setState(() => _showFloatingNav = false);
          return;
        }

        if (navigation.selectedIndex != 0) {
          navigation.selectTab(0);
          return;
        }

        await SystemNavigator.pop();
      },
      child: Scaffold(
        key: _scaffoldKey,
        drawerEdgeDragWidth: 50.0,
        appBar: AppBar(
          title: Text(_titles[safeIndex]),
          actions: [
            IconButton(
              tooltip: _showFloatingNav
                  ? 'Hide Navigation Menu'
                  : 'Show Navigation Menu',
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Icon(
                  _showFloatingNav ? Icons.close : Icons.explore_outlined,
                  key: ValueKey<bool>(_showFloatingNav),
                ),
              ),
              onPressed: () {
                setState(() => _showFloatingNav = !_showFloatingNav);
              },
            ),
          ],
        ),
        drawer: Drawer(
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryGreen,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.storefront,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              shopName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryGreen,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              AppStrings.appTagline,
                              style: TextStyle(
                                fontSize: 11,
                                color: AppTheme.textMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    children: [
                      _buildDrawerItem(navigation, safeIndex, 0, Icons.home_outlined, Icons.home, AppStrings.navHome),
                      _buildDrawerItem(navigation, safeIndex, 1, Icons.inventory_2_outlined, Icons.inventory_2, AppStrings.navProducts),
                      _buildDrawerItem(navigation, safeIndex, 2, Icons.point_of_sale_outlined, Icons.point_of_sale, AppStrings.navSales),
                      _buildDrawerItem(navigation, safeIndex, 3, Icons.shopping_bag_outlined, Icons.shopping_bag, AppStrings.navPurchases),
                      _buildDrawerItem(navigation, safeIndex, 4, Icons.inventory_outlined, Icons.inventory, AppStrings.inventory),
                      _buildDrawerItem(navigation, safeIndex, 5, Icons.account_balance_wallet_outlined, Icons.account_balance_wallet, 'Customer Khata (Udhaar)'),
                      _buildDrawerItem(navigation, safeIndex, 6, Icons.rule_folder_outlined, Icons.rule_folder, 'Restock & Suggestions'),
                      _buildDrawerItem(navigation, safeIndex, 7, Icons.delete_outline, Icons.delete, AppStrings.navWastage),
                      _buildDrawerItem(navigation, safeIndex, 8, Icons.receipt_long_outlined, Icons.receipt_long, AppStrings.navExpenses),
                      _buildDrawerItem(navigation, safeIndex, 9, Icons.analytics_outlined, Icons.analytics, 'Reports'),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildDrawerItem(navigation, safeIndex, 10, Icons.settings_outlined, Icons.settings, 'Settings'),
                      _buildDrawerItem(navigation, safeIndex, 11, Icons.auto_stories_outlined, Icons.auto_stories, 'Initial Setup Guide'),
                      _buildDrawerItem(navigation, safeIndex, 12, Icons.info_outline, Icons.info, 'About'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        body: Stack(
          children: [
            IndexedStack(
              index: safeIndex,
              children: _screens,
            ),

            // Backdrop dismissible overlay when Navigation Menu is active
            if (_showFloatingNav)
              Positioned.fill(
                child: GestureDetector(
                  onTap: () {
                    setState(() => _showFloatingNav = false);
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.25),
                  ),
                ),
              ),

            // Requirement 10: Smooth Show/Hide Navigation Floating Overlay
            Positioned(
              top: 10,
              right: 10,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                opacity: _showFloatingNav ? 1.0 : 0.0,
                child: AnimatedScale(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  scale: _showFloatingNav ? 1.0 : 0.0,
                  alignment: Alignment.topRight,
                  child: IgnorePointer(
                    ignoring: !_showFloatingNav,
                    child: Card(
                      elevation: 8,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 8,
                        ),
                        width: 230,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: const [
                                      Icon(
                                        Icons.explore,
                                        size: 18,
                                        color: AppTheme.primaryGreen,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Quick Nav',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.primaryGreen,
                                        ),
                                      ),
                                    ],
                                  ),
                                  InkWell(
                                    onTap: () {
                                      setState(() => _showFloatingNav = false);
                                    },
                                    child: const Icon(
                                      Icons.close,
                                      size: 18,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 1),
                            ListTile(
                              dense: true,
                              leading: const Icon(Icons.home, size: 20),
                              title: const Text('Home'),
                              onTap: () => _selectTab(navigation, 0),
                            ),
                            ListTile(
                              dense: true,
                              leading: const Icon(Icons.point_of_sale, size: 20),
                              title: const Text('Sales / Billing'),
                              onTap: () => _selectTab(navigation, 2),
                            ),
                            ListTile(
                              dense: true,
                              leading: const Icon(Icons.account_balance_wallet, size: 20),
                              title: const Text('Customer Khata'),
                              onTap: () => _selectTab(navigation, 5),
                            ),
                            ListTile(
                              dense: true,
                              leading: const Icon(Icons.rule_folder, size: 20),
                              title: const Text('Restock & Suggestions'),
                              onTap: () => _selectTab(navigation, 6),
                            ),
                            ListTile(
                              dense: true,
                              leading: const Icon(Icons.inventory, size: 20),
                              title: const Text('Inventory'),
                              onTap: () => _selectTab(navigation, 4),
                            ),
                            ListTile(
                              dense: true,
                              leading: const Icon(Icons.analytics, size: 20),
                              title: const Text('Reports'),
                              onTap: () => _selectTab(navigation, 9),
                            ),
                            const Divider(height: 1),
                            ListTile(
                              dense: true,
                              leading: const Icon(Icons.auto_stories, size: 20),
                              title: const Text('Setup Tutorial'),
                              onTap: () {
                                setState(() => _showFloatingNav = false);
                                SetupGuideDialog.show(context);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem(
    NavigationProvider navigation,
    int safeIndex,
    int index,
    IconData icon,
    IconData selectedIcon,
    String label,
  ) {
    final bool isSelected = safeIndex == index;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: ListTile(
        dense: true,
        visualDensity: const VisualDensity(vertical: -2),
        minVerticalPadding: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        tileColor: isSelected ? AppTheme.primaryGreen.withValues(alpha: 0.15) : null,
        selected: isSelected,
        selectedTileColor: AppTheme.primaryGreen.withValues(alpha: 0.15),
        leading: Icon(
          isSelected ? selectedIcon : icon,
          color: isSelected ? AppTheme.primaryGreen : AppTheme.textDark,
          size: 20,
        ),
        title: Text(
          label,
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? AppTheme.primaryGreen : AppTheme.textDark,
            fontSize: 13.5,
          ),
        ),
        onTap: () {
          Navigator.of(context).pop();
          if (index >= 0 && index < _screens.length) {
            navigation.selectTab(index);
          } else if (index == 11) {
            SetupGuideDialog.show(context);
          } else if (index == 12) {
            _showAboutDialog(context);
          }
        },
      ),
    );
  }
}

