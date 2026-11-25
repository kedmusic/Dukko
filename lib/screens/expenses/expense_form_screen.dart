import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/expense_categories.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/validation/product_input_validator.dart';
import '../../data/models/expense_model.dart';
import '../../providers/expense_provider.dart';

class ExpenseFormScreen extends StatefulWidget {
  const ExpenseFormScreen({super.key, this.expense});

  final ExpenseModel? expense;

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _notesController;
  late String _category;
  late DateTime _date;
  bool _saving = false;

  bool get _isEditing => widget.expense != null;

  @override
  void initState() {
    super.initState();
    final ExpenseModel? expense = widget.expense;
    _amountController = TextEditingController(
      text: expense == null
          ? ''
          : (expense.amount ~/ 100).toString() +
              (expense.amount % 100 == 0
                  ? ''
                  : '.${(expense.amount % 100).toString().padLeft(2, '0')}'),
    );
    _notesController = TextEditingController(text: expense?.notes ?? '');
    _category = expense?.category ?? ExpenseCategories.all.first;
    _date = expense?.expenseDate ?? DateTime.now();
  }

  Future<void> _selectDate() async {
    final DateTime today = DateHelpers.startOfDay(DateTime.now());
    final DateTime? selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (selected != null) setState(() => _date = selected);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final ExpenseProvider provider = context.read<ExpenseProvider>();
    final String? notes = _notesController.text.trim().isEmpty
        ? null
        : _notesController.text.trim();
    final ExpenseModel? existing = widget.expense;
    final bool saved;
    if (existing == null) {
      saved = await provider.addExpense(
        category: _category,
        amount: ProductInputValidator.rupeesToPaise(_amountController.text),
        notes: notes,
        expenseDate: _date,
      );
    } else {
      saved = await provider.updateExpense(
        ExpenseModel(
          id: existing.id,
          expenseDate: _date,
          category: _category,
          amount: ProductInputValidator.rupeesToPaise(_amountController.text),
          notes: notes,
          createdAt: existing.createdAt,
        ),
      );
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.error ?? 'Could not save expense.')),
      );
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit expense' : AppStrings.recordExpense),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: AppStrings.expenseCategory,
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: ExpenseCategories.all
                  .map(
                    (category) => DropdownMenuItem<String>(
                      value: category,
                      child: Text(category),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (value) {
                if (value != null) setState(() => _category = value);
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: const InputDecoration(
                labelText: AppStrings.expenseAmount,
                prefixText: '₹ ',
              ),
              validator: ProductInputValidator.rupees,
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _selectDate,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(
                '${AppStrings.expenseDate}: ${DateHelpers.formatDate(_date)}',
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: AppStrings.notes,
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isEditing ? 'Save changes' : AppStrings.recordExpense),
            ),
          ],
        ),
      ),
    );
  }
}
