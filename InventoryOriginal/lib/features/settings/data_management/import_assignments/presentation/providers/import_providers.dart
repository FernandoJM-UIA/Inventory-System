import 'package:flutter_riverpod/flutter_riverpod.dart';

// Data Sources
import '../../data/datasources/xls_to_csv_converter.dart';
import '../../data/datasources/csv_parser_datasource.dart';

// Repositories
import '../../domain/repositories/import_repository.dart';
import '../../data/repositories/import_repository_impl.dart';

// Dependency Providers
import '../../../../../assets/presentation/providers/asset_providers.dart';
import '../../../../assets/categories/presentation/providers/asset_category_providers.dart';
import '../../../../../../features/user_management/presentation/providers/user_providers.dart';

// --- Data Source Providers ---

final xlsToCsvConverterProvider = Provider<XlsToCsvConverter>((ref) {
  return XlsToCsvConverterImpl();
});

final csvParserProvider = Provider<CsvParserDataSource>((ref) {
  return CsvParserDataSourceImpl();
});

// --- Repository Provider ---

final importRepositoryProvider = Provider<ImportRepository>((ref) {
  return ImportRepositoryImpl(
    ref.read(xlsToCsvConverterProvider),
    ref.read(csvParserProvider),
    ref.watch(userRepositoryProvider),
    ref.watch(assetCategoryRepositoryProvider), 
    ref.watch(assetRepositoryProvider),
  );
});
