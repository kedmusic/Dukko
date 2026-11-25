import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/validation/product_input_validator.dart';
import '../../data/models/customer_khata_summary.dart';
import '../../providers/customer_khata_provider.dart';

class CustomerKhataDetailsScreen extends StatefulWidget {
  const CustomerKhataDetailsScreen({
    super.key,
    required this.customerName,
  });

  final String customerName;

  @override
  State<CustomerKhataDetailsScreen> createState() =>
      _CustomerKhataDetailsScreenState();
}

class _CustomerKhataDetailsScreenState
    extends State<CustomerKhataDetailsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CustomerKhataProvider>().loadCustomerDetails(widget.customerName);
    });
  }

  void _showRecordPaymentDialog(
    BuildContext context,
    CustomerKhataSummary customer,
  ) {
    final amountController = TextEditingController(
      text: CurrencyFormatter.formatPaise(
        customer.pendingDuePaise,
        symbol: false,
        showDecimals: true,
      ),
    );
    final notesController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Record Repayment for ${customer.customerName}'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Current Pending Due: ${CurrencyFormatter.formatPaise(customer.pendingDuePaise, showDecimals: true)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Amount Received (₹) *',
                      prefixText: '₹ ',
                    ),
                    validator: (v) {
                      final err = ProductInputValidator.rupees(v);
                      if (err != null) return err;
                      final paise = ProductInputValidator.rupeesToPaise(v!);
                      if (paise <= 0) return 'Amount must be > 0';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: notesController,
                    decoration: const InputDecoration(
                      labelText: 'Notes / Reference (Optional)',
                      hintText: 'e.g. Cash payment / GPay',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final amountPaise =
                    ProductInputValidator.rupeesToPaise(amountController.text);
                final khataProvider = context.read<CustomerKhataProvider>();
                final ok = await khataProvider.recordPayment(
                  customerName: customer.customerName,
                  amount: amountPaise,
                  notes: notesController.text.trim().isEmpty
                      ? null
                      : notesController.text.trim(),
                );
                if (mounted && ok) {
                  Navigator.pop(dialogContext);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Payment recorded successfully!')),
                  );
                }
              },
              child: const Text('Record Payment'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.customerName}\'s Khata'),
      ),
      body: Consumer<CustomerKhataProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.selectedCustomerDetails == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final customer = provider.selectedCustomerDetails;
          if (customer == null) {
            return const Center(child: Text('Customer ledger not found.'));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                customer.customerName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (customer.customerPhone != null &&
                                  customer.customerPhone!.isNotEmpty)
                                Text(
                                  '📞 ${customer.customerPhone}',
                                  style: const TextStyle(
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'Net Due',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                              Text(
                                CurrencyFormatter.formatPaise(
                                  customer.pendingDuePaise,
                                  showDecimals: true,
                                ),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _StatColumn(
                            label: 'Total Udhaar',
                            value: CurrencyFormatter.formatPaise(
                              customer.totalCreditPaise,
                              showDecimals: true,
                            ),
                          ),
                          _StatColumn(
                            label: 'Total Paid',
                            value: CurrencyFormatter.formatPaise(
                              customer.totalPaidPaise,
                              showDecimals: true,
                            ),
                            color: AppTheme.primaryGreen,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: customer.pendingDuePaise <= 0
                              ? null
                              : () => _showRecordPaymentDialog(context, customer),
                          icon: const Icon(Icons.payment),
                          label: const Text('Collect Repayment'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Transaction History',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),

              // Repayments
              if (customer.payments.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    'Repayments Received',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                ),
                ...customer.payments.map((payment) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Colors.green,
                        child: Icon(Icons.check, color: Colors.white),
                      ),
                      title: Text(
                        'Payment Received: ${CurrencyFormatter.formatPaise(payment.amount, showDecimals: true)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${DateHelpers.formatDateTime(payment.paymentDate)}'
                        '${payment.notes != null && payment.notes!.isNotEmpty ? " · ${payment.notes}" : ""}',
                      ),
                    ),
                  );
                }),
              ],

              // Credit Sales
              if (customer.sales.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Credit Bills (Udhaar)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                ),
                ...customer.sales.map((sale) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Colors.orange,
                        child: Icon(Icons.receipt, color: Colors.white),
                      ),
                      title: Text(
                        sale.invoiceNumber ?? 'Bill #${sale.id}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(DateHelpers.formatDateTime(sale.saleDate)),
                      trailing: Text(
                        CurrencyFormatter.formatPaise(
                          sale.totalAmount,
                          showDecimals: true,
                        ),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
