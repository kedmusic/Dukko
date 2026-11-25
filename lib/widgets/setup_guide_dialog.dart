import 'package:material_ui/material_ui.dart';
import '../core/theme/app_theme.dart';

class SetupGuideDialog extends StatelessWidget {
  const SetupGuideDialog({super.key});

  static void show(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => const SetupGuideDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: const [
          Icon(Icons.auto_stories, color: AppTheme.primaryGreen),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Initial Setup & Quick Guide',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              _GuideSection(
                stepNumber: '1',
                icon: Icons.storefront,
                title: 'Shop Name & Settings',
                description:
                    'Enter your shop name during first launch or in Settings. '
                    'The updated name will automatically appear everywhere (drawer, dashboard header, billing screen, and customer receipts).',
              ),
              Divider(height: 24),
              _GuideSection(
                stepNumber: '2',
                icon: Icons.inventory_2,
                title: 'Products & Inventory',
                description:
                    'Add products with selling price, cost price, and minimum stock alerts. '
                    'Track inventory movements, restock suggestions, and wastage losses automatically.',
              ),
              Divider(height: 24),
              _GuideSection(
                stepNumber: '3',
                icon: Icons.shopping_bag_outlined,
                title: 'How to Add Restock',
                description:
                    '1. Open Purchases from the menu.\n'
                    '2. Search for the product or scan its barcode.\n'
                    '3. Enter the quantity received and the price you paid.\n'
                    '4. Tap Save. Your stock updates right away.\n'
                    '5. Check Restock & Suggestions: items that are back above their minimum quantity are removed from the list.\n\n'
                    'Note: Use Purchases for new stock arriving. Use Products to edit a product\'s details, not its stock.',
              ),
              Divider(height: 24),
              _GuideSection(
                stepNumber: '4',
                icon: Icons.receipt_long,
                title: 'Fast Billing & Customer Receipts',
                description:
                    'Create fast sales bills, search items by name or barcode, apply discounts, '
                    'and toggle between Customer View and Shopkeeper Mode for invoice transparency.',
              ),
              Divider(height: 24),
              _GuideSection(
                stepNumber: '5',
                icon: Icons.account_balance_wallet,
                title: 'Customer Khata (Udhaar)',
                description:
                    'Manage customer credit balances, track overdue accounts, and record partial or full repayments seamlessly.',
              ),
              Divider(height: 24),
              _GuideSection(
                stepNumber: '6',
                icon: Icons.backup,
                title: 'Offline Security & Database Backups',
                description:
                    'Dukko operates completely offline. Go to Settings at any time to export, share, or restore a full database backup.',
              ),
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Got it!'),
        ),
      ],
    );
  }
}

class _GuideSection extends StatelessWidget {
  const _GuideSection({
    required this.stepNumber,
    required this.icon,
    required this.title,
    required this.description,
  });

  final String stepNumber;
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppTheme.primaryGreen.withOpacity(0.12),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Center(
            child: Icon(icon, color: AppTheme.primaryGreen, size: 20),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Step $stepNumber: $title',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: AppTheme.primaryGreen,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textDark,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
