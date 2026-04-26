import 'package:uuid/uuid.dart';
import 'package:csv/csv.dart';

import '../../domain/entities/import_state.dart';

abstract class CsvParserDataSource {
  Future<ImportSessionState> parseCsv(String csvData);
}

class CsvParserDataSourceImpl implements CsvParserDataSource {
  final _uuid = const Uuid();

  @override
  Future<ImportSessionState> parseCsv(String csvData) async {
    // 1. Parse CSV String to List<List<dynamic>>
    final List<List<dynamic>> rows = const CsvToListConverter(eol: '\n', shouldParseNumbers: false).convert(csvData);
    
    // 2. State to populate
    List<ImportItem<ParsingUser>> users = [];
    List<ImportItem<ParsingAsset>> assets = [];
    List<ImportItem<ParsingSection>> sections = [];
    
    String currentSectionName = '';
    ParsingUser? currentUser;
    String? employeeId;
    String? employeeName;
    // String? department; // Unused
    
    bool headerFound = false;

    for (var row in rows) {
      if (row.isEmpty) continue;

      List<String> rowStrings = row.map((e) => e?.toString().trim() ?? '').toList();
      String firstCol = rowStrings.isNotEmpty ? rowStrings[0] : '';
      
      // ----------- METADATA PARSING ------------
      if (!headerFound) {
          
          if (firstCol.toLowerCase().contains('número de empleado') || firstCol.toLowerCase().contains('numero de empleado')) {
             if (rowStrings.length > 1 && rowStrings[1].isNotEmpty) {
               employeeId = rowStrings[1];
             }
             continue;
          }
          
          if (firstCol.toLowerCase().contains('nombre empleado')) {
             if (rowStrings.length > 1 && rowStrings[1].isNotEmpty) {
               employeeName = rowStrings[1];
             }
             
             if (employeeName != null && currentUser == null) {
                String tempId = _uuid.v4();
                currentUser = ParsingUser(
                  tempId: tempId,
                  firstName: employeeName, // Valid as checked above
                  lastName: '', // Default empty, user will split in preview
                  employeeId: employeeId ?? '',
                  email: '', 
                );
                
                users.add(ImportItem(
                  id: tempId, 
                  data: currentUser, 
                  isNew: true, 
                  status: ImportStatus.pending,
                ));
             }
             continue;
          }
          
           if (firstCol.toLowerCase().contains('area/departamento') || firstCol.toLowerCase().contains('departamento')) {
              if (rowStrings.length > 1) {
                // department = rowStrings[1];
              }
              continue;
           }

          // HEADER DETECTION
          if (firstCol.toLowerCase().contains('numero uia') || 
              firstCol.toLowerCase().contains('número uia') ||
              (rowStrings.length > 1 && rowStrings[1].toLowerCase().contains('descripción'))) {
            headerFound = true;
            continue;
          }
          
          continue;
      }
      
      // ----------- CONTENT PARSING (Allocations) ------------
      if (headerFound) {
          bool isAsset = _isAssetRow(rowStrings);
          
          if (!isAsset && _hasContent(rowStrings)) {
              String potentialSection = rowStrings[0];
              
              if (potentialSection.isNotEmpty && potentialSection.length > 3) {
                 currentSectionName = potentialSection;
                 
                 // Add Section if unique
                 if (!sections.any((s) => s.data.name.toLowerCase() == currentSectionName.toLowerCase())) {
                   sections.add(ImportItem(
                     id: _uuid.v4(),
                     data: ParsingSection(name: currentSectionName, description: 'Imported Section'),
                     isNew: true,
                     status: ImportStatus.pending
                   ));
                 }
              }
              continue;
          }
          
          if (isAsset && currentUser != null) {
              String uia = rowStrings[0];
              String desc = rowStrings.length > 1 ? rowStrings[1] : '';
              String serie = rowStrings.length > 2 ? rowStrings[2] : '';
              
              if (serie.toLowerCase().contains('s/s') || serie.toLowerCase().contains('s/n')) serie = '';
              
              var parsingAsset = ParsingAsset(
                name: desc,
                uiaNumber: uia,
                serialNumber: serie,
                sectionName: currentSectionName,
                assignedUserTempId: currentUser.tempId,
                location: '',
                unitOfMeasure: 'piece'
              );
              
              assets.add(ImportItem(
                id: _uuid.v4(),
                data: parsingAsset,
                isNew: true,
                status: ImportStatus.pending
              ));
          }
      }
    }

    return ImportSessionState(
      users: users,
      assets: assets,
      sections: sections,
    );
  }

  bool _isAssetRow(List<String> row) {
    if (row.isEmpty) return false;
    String first = row[0].trim();
    String second = row.length > 1 ? row[1].trim() : '';
    
    // Asset Rule: 
    // 1. First col is not empty.
    // 2. Second col (Description) is NOT empty.
    // 3. Or first col looks like UIA (Digits or "A" + Digits)
    
    if (first.isEmpty) return false;
    
    if (second.isNotEmpty) return true; // Most reliable for CSV structure provided. Section rows have empty 2nd col.
    
    return false;
  }
  
  bool _hasContent(List<String> row) {
    return row.any((s) => s.trim().isNotEmpty);
  }
}
