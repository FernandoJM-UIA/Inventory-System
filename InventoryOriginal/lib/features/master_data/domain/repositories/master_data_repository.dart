import '../entities/master_data.dart';

abstract class MasterDataRepository {
  Future<List<MasterData>> getByType(MasterDataType type);
  Future<void> add(MasterData item);
  Future<void> update(MasterData item);
  Future<void> delete(String id); // Soft delete
}
