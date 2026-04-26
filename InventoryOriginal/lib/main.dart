import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'core/network/internal_test.dart';

import 'core/providers/storage_providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  final container = ProviderContainer();
  await container.read(localStorageInitProvider.future);

  await runInfrastructureTest();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const InventoryIberoApp(),
    ),
  );
}
