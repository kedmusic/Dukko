import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/category_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/expense_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/purchase_provider.dart';
import '../../providers/report_provider.dart';
import '../../providers/sale_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/supplier_provider.dart';
import '../../providers/wastage_provider.dart';
import '../../services/backup_service.dart';
import '../../services/notification_service.dart';
import '../../widgets/page_wrapper.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _shopNameController;
  late final TextEditingController _currencyController;
  bool _saving = false;
  bool _notificationsAllowed = true;
  final BackupService _backupService = BackupService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkNotificationStatus();
    final initialSettings = context.read<SettingsProvider>().settings;
    _shopNameController =
        TextEditingController(text: initialSettings.shopName);
    _currencyController =
        TextEditingController(text: initialSettings.currencySymbol);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadSettings();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _shopNameController.dispose();
    _currencyController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkNotificationStatus();
    }
  }

  Future<void> _checkNotificationStatus() async {
    final allowed = await NotificationService.instance.isAllowed();
    if (mounted) {
      setState(() => _notificationsAllowed = allowed);
    }
  }

  Future<void> _loadSettings() async {
    final provider = context.read<SettingsProvider>();
    await provider.load();
    if (!mounted) return;
    _shopNameController.text = provider.settings.shopName;
    _currencyController.text = provider.settings.currencySymbol;
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final provider = context.read<SettingsProvider>();
    final bool saved = await provider.save(
      shopName: _shopNameController.text.trim(),
      currencySymbol: _currencyController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? 'Shop name & settings saved successfully.'
              : provider.error ?? 'Save failed',
        ),
      ),
    );
  }

  Future<void> _reloadAllProviders() async {
    await context.read<CategoryProvider>().loadCategories();
    if (!mounted) return;
    await context.read<SupplierProvider>().loadSuppliers();
    if (!mounted) return;
    await context.read<ProductProvider>().loadProducts();
    if (!mounted) return;
    await context.read<InventoryProvider>().loadInventory();
    if (!mounted) return;
    await context.read<PurchaseProvider>().loadPurchases();
    if (!mounted) return;
    await context.read<SaleProvider>().loadSales();
    if (!mounted) return;
    await context.read<ExpenseProvider>().loadExpenses();
    if (!mounted) return;
    await context.read<WastageProvider>().load();
    if (!mounted) return;
    await context.read<DashboardProvider>().load();
    if (!mounted) return;
    context.read<ReportProvider>().setPeriodThisMonth();
  }

  Future<void> _saveBackup() async {
    try {
      final Uri? uri = await _backupService.saveBackup();
      if (!mounted || uri == null) return;
      final String path = uri.path.isEmpty ? uri.toString() : uri.path;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Backup saved to $path')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<void> _shareBackup() async {
    try {
      await _backupService.shareBackup();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<void> _restoreBackup() async {
    try {
      final File? file = await _backupService.pickRestoreFile();
      if (!mounted || file == null) return;
      final bool? confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Replace the database?'),
          content: const Text(
            'Restoring will replace all current Dukko data. '
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Restore'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      await _backupService.restoreBackup(file);
      if (!mounted) return;
      await context.read<SettingsProvider>().load();
      await _reloadAllProviders();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup restored successfully.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<void> _showAbout() async {
    await showDialog<void>(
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
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.storefront, size: 96),
            ),
            const SizedBox(height: 12),
            const Text(
              'Dukko - Offline Kirana Shop Management',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            const Text('Version 1.0.0'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageWrapper(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Form(
              key: _formKey,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Shop Details',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _shopNameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Shop Name *',
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                                ? 'Shop name is required'
                                : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _currencyController,
                        decoration: const InputDecoration(
                          labelText: 'Currency Symbol *',
                        ),
                        validator: (value) =>
                            value == null ||
                                    value.trim().isEmpty ||
                                    value.trim().runes.length > 4
                                ? 'Enter 1 to 4 characters'
                                : null,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        icon: const Icon(Icons.save),
                        onPressed: _saving ? null : _saveSettings,
                        label: _saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Save Settings'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      _notificationsAllowed
                          ? Icons.notifications_active
                          : Icons.notifications_off,
                      color:
                          _notificationsAllowed ? Colors.green : Colors.orange,
                      size: 28,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Low-stock alerts',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _notificationsAllowed
                                ? 'Notifications are allowed.'
                                : 'Notifications are turned off for this app.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () async {
                        await NotificationService.instance.openSettings();
                        await _checkNotificationStatus();
                      },
                      child: const Text('Manage'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Backup & Restore',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.backup_outlined),
                      title: const Text('Backup Database'),
                      subtitle:
                          const Text('Choose a location to save a copy'),
                      onTap: _saveBackup,
                    ),
                    const SizedBox(height: 6),
                    const Divider(height: 1),
                    const SizedBox(height: 6),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.share_outlined),
                      title: const Text('Share Backup'),
                      subtitle: const Text('Open the system share sheet'),
                      onTap: _shareBackup,
                    ),
                    const SizedBox(height: 6),
                    const Divider(height: 1),
                    const SizedBox(height: 6),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.restore_outlined),
                      title: const Text('Restore Database'),
                      subtitle: const Text(
                          'Pick and validate a backup before replacing'),
                      onTap: _restoreBackup,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('About'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _showAbout,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
