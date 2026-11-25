class PaymentMethods {
  static const String cash = 'CASH';
  static const String upi = 'UPI';
  static const String card = 'CARD';
  static const String credit = 'CREDIT';
  static const String other = 'OTHER';

  static const List<String> all = [cash, upi, card, credit, other];

  static String label(String method) {
    switch (method) {
      case cash:
        return 'Cash';
      case upi:
        return 'UPI';
      case card:
        return 'Card';
      case credit:
        return 'Credit (Udhaar)';
      case other:
        return 'Other';
      default:
        return method;
    }
  }
}
