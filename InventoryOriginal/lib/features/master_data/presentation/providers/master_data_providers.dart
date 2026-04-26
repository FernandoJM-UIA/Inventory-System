import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/master_data.dart';
import '../../domain/repositories/master_data_repository.dart';
import '../../data/repositories/master_data_repository_impl.dart';
import '../../data/datasources/master_data_datasource.dart';
import '../controllers/master_data_controller.dart';

final masterDataDataSourceProvider = Provider<MasterDataDataSource>((ref) {
  return MasterDataMockDataSource();
});

final masterDataRepositoryProvider = Provider<MasterDataRepository>((ref) {
  return MasterDataRepositoryImpl(ref.watch(masterDataDataSourceProvider));
});

final masterDataControllerProvider = StateNotifierProvider.family<MasterDataController, MasterDataState, MasterDataType>((ref, type) {
  return MasterDataController(ref.watch(masterDataRepositoryProvider), type);
});
