import '../models/asset_model.dart';

/// DataSource responsible for Firebase I/O for assets.
/// NOTE: This is currently UNUSED in mock-only mode.
/// Uses generic Map types to avoid direct Firebase dependencies.
class AssetFirebaseDataSource {
  final dynamic firestore; // Generic to avoid Firebase import
  final String appId;

  AssetFirebaseDataSource({
    required this.firestore,
    required this.appId,
  });

  // Collection reference would be created here
  // This is a placeholder for future Firebase integration

  /// Fetch all assets once (non-stream)
  Future<List<AssetModel>> getAssets() async {
    try {
      // Placeholder - would query Firestore here
      // final snapshot = await _assetsRef.get();
      // return snapshot.docs.map((doc) => AssetModel.fromMap(doc.data(), doc.id)).toList();
      throw UnimplementedError('Firebase datasource not implemented in mock-only mode');
    } catch (e) {
      rethrow;
    }
  }

  /// Watch assets realtime as a stream
  Stream<List<AssetModel>> watchAssets() {
    // Placeholder - would return Firestore stream here
    throw UnimplementedError('Firebase datasource not implemented in mock-only mode');
  }

  /// Add a new asset
  Future<String> addAsset(AssetModel asset) async {
    throw UnimplementedError('Firebase datasource not implemented in mock-only mode');
  }

  /// Update an existing asset
  Future<void> updateAsset(AssetModel asset) async {
    if (asset.id.isEmpty) {
      throw ArgumentError.value(asset.id, 'asset.id', 'Asset id is required for update');
    }
    throw UnimplementedError('Firebase datasource not implemented in mock-only mode');
  }

  /// Delete an asset by document id
  Future<void> deleteAsset(String id) async {
    throw UnimplementedError('Firebase datasource not implemented in mock-only mode');
  }
}
