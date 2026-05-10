import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../../features/assets/domain/entities/asset.dart';
import '../../features/auth/domain/entities/user.dart';

class ExportService {
  Future<void> exportAssetsToCsv(List<Asset> assets) async {
    final List<List<dynamic>> rows = [];
    
    // Header
    rows.add([
      'ID',
      'Name',
      'Serial Number',
      'UIA Number',
      'Category',
      'Location',
      'Status',
      'Assigned User',
      'Assigned Date',
      'Created At'
    ]);

    // Data
    for (final asset in assets) {
      rows.add([
        asset.id,
        asset.name,
        asset.serialNumber,
        asset.uiaNumber,
        asset.categoryId,
        asset.locationId,
        asset.status.toString().split('.').last,
        asset.assignedUserId ?? '',
        asset.assignedDate?.toIso8601String() ?? '',
        asset.createdAt.toIso8601String(),
      ]);
    }

    final csvData = const ListToCsvConverter().convert(rows);
    final directory = await getApplicationDocumentsDirectory();
    final path = '${directory.path}/assets_export_${DateTime.now().millisecondsSinceEpoch}.csv';
    final file = File(path);
    await file.writeAsString(csvData);

    // ignore: deprecated_member_use
    await Share.shareXFiles([XFile(path)], text: 'Inventory Assets CSV Export');
  }

  Future<void> exportAssetsToPdf(List<Asset> assets) async {
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Text('Inventory Assets Report', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
            ),
            pw.SizedBox(height: 20),
            pw.TableHelper.fromTextArray(
              context: context,
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
              headerHeight: 25,
              cellHeight: 30,
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.centerLeft,
                3: pw.Alignment.center,
              },
              headers: ['Name', 'Serial', 'UIA', 'Status'],
              data: assets.map((asset) => [
                asset.name,
                asset.serialNumber,
                asset.uiaNumber,
                asset.status.toString().split('.').last.toUpperCase(),
              ]).toList(),
            ),
            pw.Footer(
              leading: pw.Text('Generated on ${DateTime.now().toString()}'),
              trailing: pw.Text('Page 1'), // Simple footer
            ),
          ];
        },
      ),
    );

    await Printing.sharePdf(bytes: await doc.save(), filename: 'assets_export_${DateTime.now().millisecondsSinceEpoch}.pdf');
  }

  Future<void> exportUsersToCsv(List<User> users) async {
    final List<List<dynamic>> rows = [];
    
    // Header
    rows.add([
      'ID',
      'First Name',
      'Last Name',
      'Email',
      'Role',
      'Department',
      'Building',
      'Status'
    ]);

    // Data
    for (final user in users) {
      rows.add([
        user.id,
        user.firstName,
        user.lastName,
        user.email,
        user.role.toString().split('.').last,
        user.departmentId ?? '',
        user.buildingId ?? '',
        user.isActive ? 'Active' : 'Inactive',
      ]);
    }

    final csvData = const ListToCsvConverter().convert(rows);
    final directory = await getApplicationDocumentsDirectory();
    final path = '${directory.path}/users_export_${DateTime.now().millisecondsSinceEpoch}.csv';
    final file = File(path);
    await file.writeAsString(csvData);

    // ignore: deprecated_member_use
    await Share.shareXFiles([XFile(path)], text: 'Inventory Users CSV Export');
  }

  Future<void> exportUsersToPdf(List<User> users) async {
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Text('Inventory Users Report', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
            ),
            pw.SizedBox(height: 20),
            pw.TableHelper.fromTextArray(
              context: context,
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
              headerHeight: 25,
              cellHeight: 30,
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.centerLeft,
                3: pw.Alignment.center,
              },
              headers: ['Name', 'Email', 'Role', 'Status'],
              data: users.map((user) => [
                '${user.firstName} ${user.lastName}',
                user.email,
                user.role.toString().split('.').last.toUpperCase(),
                user.isActive ? 'ACTIVE' : 'INACTIVE',
              ]).toList(),
            ),
            pw.Footer(
              leading: pw.Text('Generated on ${DateTime.now().toString()}'),
              trailing: pw.Text('Page 1'),
            ),
          ];
        },
      ),
    );

    await Printing.sharePdf(bytes: await doc.save(), filename: 'users_export_${DateTime.now().millisecondsSinceEpoch}.pdf');
  }
}
