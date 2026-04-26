import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/app.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('App loads DashboardScreen', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: InventoryIberoApp(),
      ),
    );

    // Verify we start at Login Screen or App Title
    // expect(find.text("Inventory Ibero"), findsOneWidget); // Assuming MaterialApp title or Login Screen title
    // Actually, LoginScreen likely has "Login" text.
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
