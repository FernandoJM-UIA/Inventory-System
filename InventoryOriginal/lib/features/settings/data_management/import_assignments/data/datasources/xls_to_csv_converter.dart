import 'dart:typed_data';
import 'package:spreadsheet_decoder/spreadsheet_decoder.dart';
import 'package:csv/csv.dart';

abstract class XlsToCsvConverter {
  Future<String> convertXlsToCsv(Uint8List fileBytes);
}

class XlsToCsvConverterImpl implements XlsToCsvConverter {
  @override
  Future<String> convertXlsToCsv(Uint8List fileBytes) async {
    // 1. Decode generic spreadsheet
    var decoder = SpreadsheetDecoder.decodeBytes(fileBytes, update: true);
    
    if (decoder.tables.isEmpty) {
      throw Exception("No sheets found in the Excel file.");
    }
    
    // 2. Get first sheet
    var table = decoder.tables.values.first;
    
    // 3. Convert to List<List<dynamic>> for CSV converter
    // Replace nulls with empty strings
    List<List<dynamic>> rows = table.rows.map((row) {
      return row.map((cell) => cell?.toString() ?? '').toList();
    }).toList();
    
    // 4. Convert to CSV String
    final csvConverter = const ListToCsvConverter();
    return csvConverter.convert(rows);
  }
}
