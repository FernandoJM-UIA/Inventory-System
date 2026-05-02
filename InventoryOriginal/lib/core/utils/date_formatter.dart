import 'package:intl/intl.dart';

class DateFormatter {
  static String formatTime(DateTime dateTime) {
    // Format: hh:mm a (AM/PM) and convert to local time
    return DateFormat('hh:mm a').format(dateTime.toLocal());
  }

  static String formatDate(DateTime dateTime) {
    // Format: dd/MM/yyyy and convert to local time
    return DateFormat('dd/MM/yyyy').format(dateTime.toLocal());
  }

  static String formatShortDate(DateTime dateTime) {
    return DateFormat('MMM d').format(dateTime.toLocal());
  }

  static String formatYear(DateTime dateTime) {
    return DateFormat('yyyy').format(dateTime.toLocal());
  }

  static String formatFullDateTime(DateTime dateTime) {
    return DateFormat('MMM dd, yyyy • hh:mm a').format(dateTime.toLocal());
  }
}
