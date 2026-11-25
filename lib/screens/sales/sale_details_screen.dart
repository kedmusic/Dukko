import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/payment_methods.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_helpers.dart';
import '../../data/models/sale_model.dart';
import '../../providers/sale_provider.dart';
import '../../providers/settings_provider.dart';

class SaleDetailsScreen extends StatefulWidget {
  const SaleDetailsScreen({super.key, required this.saleId});

  final int saleId;

  @override
  State<SaleDetailsScreen> createState() => _SaleDetailsScreenState();
}

class _SaleDetailsScreenState extends State<SaleDetailsScreen> {
  late final Future<SaleModel?> _saleFuture;
  bool _isShopkeeperView = false;

  @override
  void initState() {
    super.initState();
    _saleFuture = context.read<SaleProvider>().getSaleById(widget.saleId);
  }

  @override
  Widget build(BuildContext context) {
    final settingsProvider = context.watch<SettingsProvider>();
    final shopName = settingsProvider.settings.shopName.isNotEmpty
        ? settingsProvider.settings.shopName
        : AppStrings.appName;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.saleDetails),
        actions: [
          IconButton(
            tooltip: _isShopkeeperView ? 'Customer Receipt Mode' : 'Shopkeeper Mode',
            icon: Icon(_isShopkeeperView ? Icons.visibility : Icons.visibility_off),
            onPressed: () {
              setState(() => _isShopkeeperView = !_isShopkeeperView);
            },
          ),
        ],
      ),
      body: FutureBuilder<SaleModel?>(
        future: _saleFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  snapshot.error.toString(),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final SaleModel? sale = snapshot.data;
          if (sale == null) return const Center(child: Text('Bill not found.'));
          final int subtotal = (sale.items ?? const [])
              .fold(0, (total, item) => total + item.totalPrice);

          final bool hideDiscount = sale.isPersonalDiscount && !_isShopkeeperView;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Store Name Receipt Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.storefront,
                            color: AppTheme.primaryGreen,
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              shopName,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryGreen,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        AppStrings.appTagline,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 8),
                      _SaleDetailRow(
                        label: 'Invoice',
                        value: sale.invoiceNumber ?? 'Sale ${sale.id}',
                      ),
                      _SaleDetailRow(
                        label: 'Date',
                        value: DateHelpers.formatDateTime(sale.saleDate),
                      ),
                      if (sale.customerName != null && sale.customerName!.isNotEmpty)
                        _SaleDetailRow(
                          label: 'Customer',
                          value: '${sale.customerName}'
                              '${sale.customerPhone != null && sale.customerPhone!.isNotEmpty ? " (${sale.customerPhone})" : ""}',
                        ),
                      _SaleDetailRow(
                        label: AppStrings.paymentMode,
                        value: PaymentMethods.label(sale.paymentMode),
                      ),
                      if (!hideDiscount) ...[
                        _SaleDetailRow(
                          label: 'Subtotal',
                          value: CurrencyFormatter.formatPaise(
                            subtotal,
                            showDecimals: true,
                          ),
                        ),
                        if (sale.discountAmount > 0)
                          _SaleDetailRow(
                            label: sale.isPersonalDiscount
                                ? 'Personal Discount (Shopkeeper)'
                                : 'Discount',
                            value: CurrencyFormatter.formatPaise(
                              sale.discountAmount,
                              showDecimals: true,
                            ),
                          ),
                      ],
                      const Divider(),
                      _SaleDetailRow(
                        label: 'Total',
                        value: CurrencyFormatter.formatPaise(
                          sale.totalAmount,
                          showDecimals: true,
                        ),
                        prominent: true,
                      ),
                      if (sale.isPersonalDiscount)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            hideDiscount
                                ? 'Customer View (Personal discount hidden)'
                                : 'Shopkeeper View (Personal discount visible)',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      if (sale.notes?.isNotEmpty ?? false)
                        _SaleDetailRow(
                          label: AppStrings.notes,
                          value: sale.notes!,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppStrings.saleItems,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              ...(sale.items ?? const []).map(
                (item) => Card(
                  child: ListTile(
                    title: Text(item.product?.name ?? 'Product'),
                    subtitle: Text(
                      '${item.quantity} ${item.product?.unit ?? ''}'
                      ' × ${CurrencyFormatter.formatPaise(item.sellingPrice, showDecimals: true)}',
                    ),
                    trailing: Text(
                      CurrencyFormatter.formatPaise(
                        item.totalPrice,
                        showDecimals: true,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SaleDetailRow extends StatelessWidget {
  const _SaleDetailRow({
    required this.label,
    required this.value,
    this.prominent = false,
  });

  final String label;
  final String value;
  final bool prominent;

  @override
  Widget build(BuildContext context) {
    final TextStyle? style = prominent
        ? Theme.of(context).textTheme.titleLarge
        : Theme.of(context).textTheme.bodyLarge;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: style)),
          Flexible(
            child: Text(value, textAlign: TextAlign.end, style: style),
          ),
        ],
      ),
    );
  }
}
