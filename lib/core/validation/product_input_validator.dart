class ProductInputValidator {
  static final RegExp _rupeePattern = RegExp(r'^\d+(?:\.\d{1,2})?$');
  static final RegExp _quantityPattern = RegExp(r'^\d+(?:\.\d+)?$');
  static final BigInt _maxPaise = BigInt.parse('9223372036854775807');

  static String? requiredText(String? value) {
    return value == null || value.trim().isEmpty
        ? 'This field is required'
        : null;
  }

  static String? rupees(String? value) {
    final String input = value?.trim() ?? '';
    if (input.isEmpty) return 'This field is required';
    if (!_rupeePattern.hasMatch(input)) {
      return 'Enter a valid amount with up to 2 decimal places';
    }
    final List<String> parts = input.split('.');
    final BigInt rupeesPart = BigInt.parse(parts.first);
    final BigInt paisePart = BigInt.parse(
      parts.length == 1 ? '0' : parts.last.padRight(2, '0'),
    );
    if (rupeesPart * BigInt.from(100) + paisePart > _maxPaise) {
      return 'Amount is too large';
    }
    return null;
  }

  static String? quantity(String? value) {
    final String input = value?.trim() ?? '';
    if (input.isEmpty) return 'This field is required';
    if (!_quantityPattern.hasMatch(input)) {
      return 'Enter a valid quantity';
    }
    final double parsed = double.parse(input);
    if (!parsed.isFinite) return 'Enter a valid quantity';
    return null;
  }

  static int rupeesToPaise(String value) {
    final String input = value.trim();
    if (rupees(input) != null) {
      throw FormatException('Invalid rupee amount.', value);
    }

    final List<String> parts = input.split('.');
    final BigInt rupeesPart = BigInt.parse(parts.first);
    final BigInt paisePart = BigInt.parse(
      parts.length == 1 ? '0' : parts.last.padRight(2, '0'),
    );
    return (rupeesPart * BigInt.from(100) + paisePart).toInt();
  }

  static double quantityToDouble(String value) {
    if (quantity(value) != null) {
      throw FormatException('Invalid quantity.', value);
    }
    return double.parse(value.trim());
  }

  static String? product({
    required String name,
    required int? categoryId,
    required String unit,
    required int purchasePricePaise,
    required int sellingPricePaise,
    required double stock,
    required double lowStockLimit,
    required String? barcode,
  }) {
    if (requiredText(name) != null) return 'Product name is required';
    if (categoryId == null) return 'Select a category';
    if (requiredText(unit) != null) return 'Select a unit';
    if (purchasePricePaise < 0 || sellingPricePaise < 0) {
      return 'Prices cannot be negative';
    }
    if (!stock.isFinite || stock < 0) return 'Stock cannot be negative';
    if (!lowStockLimit.isFinite || lowStockLimit < 0) {
      return 'Low-stock limit cannot be negative';
    }
    if (barcode != null && barcode.length > 64) {
      return 'Barcode must be 64 characters or fewer';
    }
    return null;
  }
}
