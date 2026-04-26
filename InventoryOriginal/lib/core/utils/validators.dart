class Validators {
  static String? required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "This field is required";
    }
    return null;
  }

  static String? positiveNumber(String? value) {
    if (value == null || value.isEmpty) return "Required";
    final n = int.tryParse(value);
    if (n == null) return "Must be a number";
    if (n < 0) return "Must be positive";
    return null;
  }

  static String? minStockValid(String? value, String? currentStockValue) {
    if (value == null || value.isEmpty) return "Required";
    final min = int.tryParse(value);
    final stock = int.tryParse(currentStockValue ?? '');

    if (min == null) return "Must be numeric";
    if (min < 0) return "Must be positive";

    if (stock != null && min > stock) {
      return "Min stock cannot exceed current stock";
    }

    return null;
  }
}
