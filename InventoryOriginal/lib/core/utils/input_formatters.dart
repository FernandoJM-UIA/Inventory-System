import 'package:flutter/services.dart';

/// Allows only digits (0–9).
class DigitsOnlyFormatter extends FilteringTextInputFormatter {
  DigitsOnlyFormatter() : super.allow(RegExp(r'[0-9]'));
}

/// Forces text to be uppercase automatically.
class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue,
      TextEditingValue newValue,
      ) {
    return newValue.copyWith(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}

/// Trims whitespace on save (used inside TextFormField onSaved).
String trimText(String? value) {
  return value?.trim() ?? '';
}
