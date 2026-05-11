import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/features/assets/domain/entities/asset_history_log.dart';
import 'package:inventory_ibero/features/assets/domain/entities/bulk_status_result.dart';
import 'package:inventory_ibero/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:inventory_ibero/features/auth/presentation/providers/auth_providers.dart';
import 'package:inventory_ibero/features/auth/presentation/controllers/auth_controller.dart';
import 'package:inventory_ibero/features/auth/domain/entities/user.dart';
import 'package:inventory_ibero/features/assets/presentation/providers/asset_providers.dart';
import 'package:inventory_ibero/features/assets/domain/entities/asset.dart';
import 'package:inventory_ibero/features/assets/domain/repositories/asset_repository.dart';
import 'package:inventory_ibero/features/user_management/presentation/providers/user_providers.dart';
import 'package:inventory_ibero/features/user_management/domain/repositories/user_repository.dart';

// Fakes
class FakeAssetRepository implements AssetRepository {
  @override
  Future<List<Asset>> getAssets({
    AssetStatus? status,
    String? locationId,
    int? page,
    String? search,
  }) async {
    return [
      Asset(
        id: '1',
        name: 'Asset 1',
        serialNumber: '123',
        uiaNumber: 'UIA1',
        categoryId: 's1',
        locationId: 'l1',
        unitOfMeasureId: 'u1',
        status: AssetStatus.assigned,
        assignedUserId: '2', // Assigned to employee
        imageUrl: '',
        createdAt: DateTime.now(),
      ),
      Asset(
        id: '2',
        name: 'Asset 2',
        serialNumber: '456',
        uiaNumber: 'UIA2',
        categoryId: 's1',
        locationId: 'l1',
        unitOfMeasureId: 'u1',
        status: AssetStatus.available,
        assignedUserId: null,
        imageUrl: '',
        createdAt: DateTime.now(),
      )
    ];
  }

  @override
  Future<Asset> getAssetById(String id) async {
    final assets = await getAssets();
    return assets.firstWhere((a) => a.id == id);
  }
  
  @override
  Future<List<Asset>> getAssetsByUserId(String userId) async {
      return (await getAssets()).where((a) => a.assignedUserId == userId).toList();
  }

  @override
  Future<Map<String, int>> getAssetStats() async {
    return {'total': 2, 'assigned': 1, 'available': 1, 'maintenance': 0};
  }

  // Stubs for other methods
  @override Future<void> addAsset(Asset asset) async {}
  @override Future<void> addAssets(List<Asset> assets) async {}
  @override Future<Asset?> lookupAssetByUia(String uiaNumber) async => null;
  @override Future<BulkStatusResult> bulkUpdateStatus({required List<String> assetIds, required String status, String? assignedTo, String? returnDeadline, String? notes}) async => throw UnimplementedError();
  @override Future<void> deleteAsset(String id) async {}
  @override Future<void> deleteAssets(List<String> ids) async {}
  @override Future<List<AssetHistoryLog>> getAssetHistory(String assetId) async => [];
  @override Future<List<AssetHistoryLog>> getHistoryByUserId(String userId) async => [];
  @override Future<List<AssetHistoryLog>> getRecentHistory({int limit = 5}) async => [];
  @override Future<void> logHistory(AssetHistoryLog log) async {}
  @override Future<void> logHistoryBatch(List<AssetHistoryLog> logs) async {}
  @override Future<void> returnAsset(String assetId, String notes) async {}
  @override Future<void> updateAsset(Asset asset) async {}
  @override Future<void> updateAssetStatus(String assetId, AssetStatus newStatus, String notes) async {}
  @override
  Future<void> changeAssetStatus({
    required String assetId,
    required String status,
    String? assignedTo,
    String? notes,
  }) async {}

  @override
  Future<Asset> uploadImage(String assetId, String filePath) async {
    return await getAssetById(assetId);
  }
}

class FakeUserRepository implements UserRepository {
    @override Future<List<User>> getUsers({String? departmentId, String? searchQuery}) async => [];
    
    // Stubs
    @override Future<void> createUser(User user) async {}
    @override Future<void> deleteUser(String id) async {}
    @override Future<void> deleteUsers(List<String> ids) async {}
    @override Future<User?> getUserById(String id) async => null;
    @override Future<void> updateUser(User user) async {}
    @override Future<User> uploadImage(String userId, String filePath) async {
      throw UnimplementedError();
    }
}

// Mock Auth Controller to avoid super constructor issues
class MockAuthController extends StateNotifier<AuthState> implements AuthController {
  MockAuthController() : super(const AuthAuthenticated(
        User(
          id: '2',
          email: 'employee@test.com',
          firstName: 'Employee',
          lastName: 'Test',
          role: UserRole.employee,
          isActive: true,
          photoUrl: null,
        ),
      ));

  @override
  Future<void> checkSession() async {} // Do nothing

  @override
  Future<void> login(String email, String password) async {}

  @override
  Future<void> loginAsGuest() async {}

  @override
  Future<void> logout() async {}
}

class FakeAdminAuthController extends StateNotifier<AuthState> implements AuthController {
  FakeAdminAuthController() : super(const AuthAuthenticated(
        User(
          id: '1',
          email: 'admin@test.com',
          firstName: 'Admin',
          lastName: 'Test',
          role: UserRole.admin,
          isActive: true,
          photoUrl: null,
        ),
      ));

    @override Future<void> checkSession() async {}
    @override Future<void> login(String e, String p) async {}
    @override Future<void> loginAsGuest() async {}
    @override Future<void> logout() async {}
}

void main() {
  testWidgets('Employee Dashboard Test: Restrictions applied', (WidgetTester tester) async {
    // Set a large enough screen size so BottomNavigationBar renders
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
             authControllerProvider.overrideWith((ref) => MockAuthController()),
             assetRepositoryProvider.overrideWithValue(FakeAssetRepository()),
             userRepositoryProvider.overrideWithValue(FakeUserRepository()),
        ],
        child: const MaterialApp(
          home: DashboardScreen(),
        ),
      ),
    );
    await tester.pump(); 
    await tester.pump(); 
    await tester.pump(const Duration(seconds: 1)); 
    await tester.pump();

    // 1. Verify Bottom Nav - "Assign", "Users", "Settings" should be missing
    // We expect "Home" and "Assets".
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Assets'), findsOneWidget);
    expect(find.text('Assign'), findsNothing); // Restricted
    expect(find.text('Users'), findsNothing); // Restricted
    expect(find.text('Settings'), findsNothing); // Restricted

    // 2. Click on Assets tab
    await tester.tap(find.text('Assets'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1)); 
    await tester.pump();

    // 3. Verify Asset List Restrictions
    // FAB (Create Asset) should be missing
    expect(find.byType(FloatingActionButton), findsNothing);
    
    // Asset 1 (Assigned to employee) should be visible (if we mocked filtering correctly in controller)
    // Note: The controller logic uses `ref.read(authController)` to filter.
    // Since we overrode AuthController, it should work.
    
    // Wait, `AssetListScreen` loads assets on init.
    // `AssetController` logic:
    // if (user.role == UserRole.employee) assets = assets.where...
    
    // We need to ensure the `AssetController` properly filters. 
    // And since `AssetListScreen` is displayed, we can check if "Asset 1" is there and "Asset 2" is NOT there?
    // Actually, `MockAssetRepository` returns all assets in `getAssets`. 
    // The filtering happens in `AssetController`.
    
    // Let's verify "Asset 1" is present.
    expect(find.text('Asset 1'), findsOneWidget);
    
    // "Asset 2" (unassigned) should NOT be present if filtering works.
    expect(find.text('Asset 2'), findsNothing);

    // 4. Verify Action Buttons (Edit/Delete) missing on Asset Card
    // We need to find the card for Asset 1.
    // The actions are Row of icons.
    expect(find.byIcon(Icons.edit), findsNothing);
    expect(find.byIcon(Icons.delete), findsNothing);
  });
}
