/// PIP Currency Helper
/// 1 PIP = 1000 Indian Rupees
/// Used for: commissions, payouts, installment amounts, token amounts, deal amounts
/// NOT used for: property prices (unit prices stay in ₹)

class PipHelper {
  static const double rupeePerPip = 1000.0;

  /// Convert rupees to PIP
  static double toPip(double rupees) => rupees / rupeePerPip;

  /// Convert PIP to rupees
  static double toRupees(double pip) => pip * rupeePerPip;

  /// Format a rupee amount as PIP with up to 2 decimal places
  /// e.g., 13699 => "13.70 PIP"
  static String formatPip(dynamic amountInRupees) {
    double rupees = 0;
    if (amountInRupees is num) {
      rupees = amountInRupees.toDouble();
    } else if (amountInRupees is String) {
      rupees = double.tryParse(
            amountInRupees.replaceAll(RegExp(r'[^0-9.]'), ''),
          ) ??
          0;
    }
    final pip = rupees / rupeePerPip;
    if (pip == pip.truncateToDouble()) {
      return '${pip.toStringAsFixed(0)} PIP';
    }
    // Up to 2 decimal places, strip trailing zeros
    final formatted = pip.toStringAsFixed(2);
    return '$formatted PIP';
  }

  /// Format a rupee string amount as PIP for display
  /// Returns e.g. "13.70 PIP"
  static String formatPipFromString(String amountStr) {
    final cleaned = amountStr.replaceAll(RegExp(r'[^0-9.]'), '');
    final rupees = double.tryParse(cleaned) ?? 0;
    return formatPip(rupees);
  }

  /// Format PIP with coin icon prefix
  /// Returns e.g. "🪙 13.70 PIP"
  static String formatPipWithIcon(dynamic amountInRupees) {
    return '🪙 ${formatPip(amountInRupees)}';
  }

  /// Format as "X PIP" for compact display (integer when whole, 2dp otherwise)
  static String formatPipCompact(dynamic amountInRupees) {
    return formatPip(amountInRupees);
  }

  /// Used in WhatsApp messages — keep rupees for client-facing messages
  /// but can be changed to PIP if needed
  static String formatForWhatsApp(dynamic amountInRupees) {
    double rupees = 0;
    if (amountInRupees is num) {
      rupees = amountInRupees.toDouble();
    } else if (amountInRupees is String) {
      rupees = double.tryParse(
            amountInRupees.replaceAll(RegExp(r'[^0-9.]'), ''),
          ) ??
          0;
    }
    final pip = rupees / rupeePerPip;
    final formatted =
        pip == pip.truncateToDouble()
            ? pip.toStringAsFixed(0)
            : pip.toStringAsFixed(2);
    return '$formatted PIP';
  }
}
