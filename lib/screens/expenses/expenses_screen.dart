import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/expense_categories.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_helpers.dart';
import '../../data/models/expense_model.dart';
import '../../providers/expense_provider.dart';
import '../../providers/navigation_provider.dart';
import 'expense_form_screen.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  DateTimeRange? _dateRange;
  String? _category;
  bool _loaded = false;

  Future<void> _loadExpenses() {
    final DateTimeRange? range = _dateRange;
    return context.read<ExpenseProvider>().loadExpenses(
          start: range == null ? null : DateHelpers.startOfDay(range.start),
          endExclusive: range == null
              ? null
              : DateHelpers.startOfDay(range.end.add(const Duration(days: 1))),
          category: _category,
        );
  }

  Future<void> _selectDateRange() async {
    final DateTime today = DateHelpers.startOfDay(DateTime.now());
    final DateTimeRange? range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: today,
      initialDateRange: _dateRange ??
          DateTimeRange(start: today, end: today),
    );
    if (range == null) return;
    setState(() => _dateRange = range);
    await _loadExpenses();
  }

  Future<void> _openExpenseForm({ExpenseModel? expense}) async {
    final bool? saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ExpenseFormScreen(expense: expense),
      ),
    );
    if (saved == true && mounted) await _loadExpenses();
  }

  @override
  Widget build(BuildContext context) {
    final bool isSelected =
        context.watch<NavigationProvider>().selectedIndex == 8;
    if (isSelected && !_loaded) {
      _loaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadExpenses();
      });
    }

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _selectDateRange,
                    icon: const Icon(Icons.date_range),
                    label: Text(
                      _dateRange == null
                          ? 'All dates'
                          : '${DateHelpers.formatDate(_dateRange!.start)}'
                              ' – ${DateHelpers.formatDate(_dateRange!.end)}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (_dateRange != null)
                  IconButton(
                    tooltip: 'Clear date filter',
                    onPressed: () {
                      setState(() => _dateRange = null);
                      _loadExpenses();
                    },
                    icon: const Icon(Icons.clear),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButtonFormField<String?>(
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: AppStrings.expenseCategory,
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('All categories'),
                ),
                ...ExpenseCategories.all.map(
                  (category) => DropdownMenuItem<String?>(
                    value: category,
                    child: Text(category),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() => _category = value);
                _loadExpenses();
              },
            ),
          ),
          Expanded(
            child: Consumer<ExpenseProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading && provider.expenses.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (provider.error != null && provider.expenses.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        provider.error!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: _loadExpenses,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _ExpenseTotalCard(
                              label: AppStrings.dailyExpenses,
                              paise: provider.todayTotal,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ExpenseTotalCard(
                              label: AppStrings.monthlyExpenses,
                              paise: provider.monthTotal,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (provider.expenses.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Center(child: Text('No expenses found.')),
                        )
                      else
                        ...provider.expenses.map(_buildExpenseTile),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'expenses-add-fab',
        onPressed: () => _openExpenseForm(),
        icon: const Icon(Icons.add),
        label: const Text(AppStrings.recordExpense),
      ),
    );
  }

  Widget _buildExpenseTile(ExpenseModel expense) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.payments_outlined)),
        title: Text(
          expense.category,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${DateHelpers.formatDate(expense.expenseDate)}'
          '${expense.notes == null || expense.notes!.isEmpty ? '' : ' · ${expense.notes}'}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Text(
          CurrencyFormatter.formatPaise(expense.amount, showDecimals: true),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        onTap: () => _openExpenseForm(expense: expense),
      ),
    );
  }
}

class _ExpenseTotalCard extends StatelessWidget {
  const _ExpenseTotalCard({required this.label, required this.paise});

  final String label;
  final int paise;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 6),
            Text(
              CurrencyFormatter.formatPaise(paise),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}
