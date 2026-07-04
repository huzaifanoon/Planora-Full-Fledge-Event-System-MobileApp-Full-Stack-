import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

class Helpers {
  const Helpers._();

  static final DateFormat _dateFormatter = DateFormat('d MMM y');
  static final NumberFormat _currencyFormatter = NumberFormat.decimalPattern(
    'en_PK',
  );
  static const Uuid _uuid = Uuid();

  static String formatDate(DateTime date) {
    return _dateFormatter.format(date);
  }

  static String formatCurrency(double amount) {
    return 'PKR ${_currencyFormatter.format(amount.round())}';
  }

  static String timeAgo(DateTime date) {
    final difference = DateTime.now().difference(date);

    if (difference.inSeconds < 60) {
      return 'just now';
    }
    if (difference.inMinutes < 60) {
      final minutes = difference.inMinutes;
      return '$minutes minute${minutes == 1 ? '' : 's'} ago';
    }
    if (difference.inHours < 24) {
      final hours = difference.inHours;
      return '$hours hour${hours == 1 ? '' : 's'} ago';
    }
    if (difference.inDays < 30) {
      final days = difference.inDays;
      return '$days day${days == 1 ? '' : 's'} ago';
    }
    if (difference.inDays < 365) {
      final months = difference.inDays ~/ 30;
      return '$months month${months == 1 ? '' : 's'} ago';
    }

    final years = difference.inDays ~/ 365;
    return '$years year${years == 1 ? '' : 's'} ago';
  }

  static String generateTicketId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final suffix = _uuid.v4().split('-').first.toUpperCase();
    return 'EVR-$timestamp-$suffix'.toUpperCase();
  }

  static String capitalizeFirst(String s) {
    if (s.isEmpty) {
      return s;
    }
    return s[0].toUpperCase() + s.substring(1);
  }
}
