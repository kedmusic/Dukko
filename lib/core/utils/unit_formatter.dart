import '../constants/app_units.dart';

class UnitFormatter {
  static const List<String> standardUnits = AppUnits.standard;

  /// Formats double quantity cleanly (e.g. 1.0 -> "1", 1.50 -> "1.5", 2.25 -> "2.25")
  static String formatQuantity(double quantity, {String? unit}) {
    String qtyStr;
    if (quantity == quantity.roundToDouble()) {
      qtyStr = quantity.toInt().toString();
    } else {
      qtyStr = quantity.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
    }

    if (unit != null && unit.isNotEmpty) {
      return '$qtyStr $unit';
    }
    return qtyStr;
  }

  /// Parses user quantity input safely
  static double parseQuantity(String? input) {
    if (input == null || input.trim().isEmpty) {
      return 0.0;
    }
    final String clean = input.trim();
    final double? parsed = double.tryParse(clean);
    return parsed ?? 0.0;
  }
}
