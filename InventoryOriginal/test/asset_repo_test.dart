import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_ibero/features/assets/data/repositories/asset_repository_mock.dart';
import 'package:inventory_ibero/features/assets/domain/entities/asset.dart';

void main() {
  late AssetRepositoryMock repository;

  setUp(() {
    repository = AssetRepositoryMock();
  });

  test('getAssets returns initial data', () async {
    final assets = await repository.getAssets();
    expect(assets, isNotEmpty);
    expect(assets.length, 5); // Initial seed data
  });

  test('addAsset updates the list', () async {
    final newAsset = Asset(
      id: 'new_1',
      name: 'New Asset',
      serialNumber: 'SN123',
      uiaNumber: 'UIA123',
      categoryId: 'test_category',
      locationId: 'test_location',
      unitOfMeasureId: 'Unit',
      status: AssetStatus.available,
      createdAt: DateTime.now(),
      imageUrl: 'https://placehold.co/600x400/png',
    );

    await repository.addAsset(newAsset);
    
    final assets = await repository.getAssets();
    expect(assets.length, 6);
    expect(assets.any((a) => a.id == 'new_1'), true);
  });
}
