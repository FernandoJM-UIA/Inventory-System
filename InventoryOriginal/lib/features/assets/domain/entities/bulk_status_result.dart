class BulkStatusResult {
  final int total;
  final int processed;
  final int failed;
  final List<BulkStatusItem> results;

  const BulkStatusResult({
    required this.total,
    required this.processed,
    required this.failed,
    required this.results,
  });
}

class BulkStatusItem {
  final String assetId;
  final String status; // 'success' or 'failed'
  final String? reason;

  const BulkStatusItem({
    required this.assetId,
    required this.status,
    this.reason,
  });
}
