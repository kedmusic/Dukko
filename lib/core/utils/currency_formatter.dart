import 'package:intl/intl.dart';

class CurrencyFormatter {
  static String currencySymbol = '₹';

  /// Converts integer paise to double Rupees (e.g. 150050 -> 1500.50)
  static double paiseToRupees(int paise) {
    return paise / 100.0;
  }

  /// Converts double Rupees to integer paise (e.g. 1500.50 -> 150050)
  static int rupeesToPaise(double rupees) {
    return (rupees * 100).round();
  }

  /// Formats integer paise to Rupee string (e.g. 15000000 -> "₹1,50,000")
  static String formatPaise(
    int paise, {
    bool symbol = true,
    bool showDecimals = false,
  }) {
    final double rupees = paiseToRupees(paise);
    if (!symbol) {
      return showDecimals
          ? NumberFormat.currency(
              locale: 'en_IN',
              symbol: '',
              decimalDigits: 2,
            ).format(rupees).trim()
          : NumberFormat.currency(
              locale: 'en_IN',
              symbol: '',
              decimalDigits: 0,
            ).format(rupees).trim();
    }

    if (!showDecimals && paise % 100 == 0) {
      return NumberFormat.currency(
        locale: 'en_IN',
        symbol: currencySymbol,
        decimalDigits: 0,
      ).format(rupees);
    }
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: currencySymbol,
      decimalDigits: 2,
    ).format(rupees);
  }

  /// Parses user Rupee input string (e.g. "1500.50", "₹1,50,000", "1500") into integer paise safely
  static int parseRupeesToPaise(String? input) {
    if (input == null || input.trim().isEmpty) {
      return 0;
    }
    // Remove symbols, commas, spaces
    final String clean = input.replaceAll('₹', '').replaceAll(',', '').trim();
    if (clean.isEmpty) return 0;

    final double? rupees = double.tryParse(clean);
    if (rupees == null || rupees.isNaN || rupees.isInfinite) {
      return 0;
    }
    return (rupees * 100).round();
  }
}
