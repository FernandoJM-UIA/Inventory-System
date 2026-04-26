import '../../domain/entities/master_data.dart';
import '../../domain/repositories/master_data_repository.dart';
import '../datasources/master_data_datasource.dart';
import '../models/master_data_model.dart';

class MasterDataRepositoryImpl implements MasterDataRepository {
  final MasterDataDataSource dataSource;

  MasterDataRepositoryImpl(this.dataSource);

  @override
  Future<List<MasterData>> getByType(MasterDataType type) async {
    return await dataSource.getByType(type);
  }

  @override
  Future<void> add(MasterData item) async {
    await dataSource.add(MasterDataModel.fromEntity(item));
  }

  @override
  Future<void> update(MasterData item) async {
    await dataSource.update(MasterDataModel.fromEntity(item));
  }

  @override
  Future<void> delete(String id) async {
    await dataSource.delete(id);
  }
}
