import 'asset.dart';

enum ScanStatus {
  notFound,
  restricted,
  authorized,
}

class ScanResult {
  final ScanStatus status;
  final String message;
  final Asset? asset;

  const ScanResult({
    required this.status,
    required this.message,
    this.asset,
  });
}
