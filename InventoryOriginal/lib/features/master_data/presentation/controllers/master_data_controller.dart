import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/master_data.dart';
import '../../domain/repositories/master_data_repository.dart';

abstract class MasterDataState {
  const MasterDataState();
}

class MasterDataInitial extends MasterDataState {
  const MasterDataInitial();
}

class MasterDataLoading extends MasterDataState {
  const MasterDataLoading();
}

class MasterDataLoaded extends MasterDataState {
  final List<MasterData> items;
  const MasterDataLoaded(this.items);
}

class MasterDataError extends MasterDataState {
  final String message;
  const MasterDataError(this.message);
}

class MasterDataController extends StateNotifier<MasterDataState> {
  final MasterDataRepository _repository;
  final MasterDataType _type;

  MasterDataController(this._repository, this._type) : super(const MasterDataInitial()) {
    loadItems();
  }

  Future<void> loadItems() async {
    state = const MasterDataLoading();
    try {
      final items = await _repository.getByType(_type);
      state = MasterDataLoaded(items);
    } catch (e) {
      state = MasterDataError(e.toString());
    }
  }

  Future<void> add(String name, String? description) async {
    try {
      final newItem = MasterData(
        id: DateTime.now().millisecondsSinceEpoch.toString(), // Mock ID
        type: _type,
        name: name,
        description: description,
      );
      await _repository.add(newItem);
      await loadItems();
    } catch (e) {
      state = MasterDataError(e.toString());
    }
  }

  Future<void> update(String id, String name, String? description) async {
    try {
      final updatedItem = MasterData(
        id: id,
        type: _type,
        name: name,
        description: description,
      );
      await _repository.update(updatedItem);
      await loadItems();
    } catch (e) {
      state = MasterDataError(e.toString());
    }
  }

  Future<void> delete(String id) async {
    try {
      await _repository.delete(id);
      await loadItems();
    } catch (e) {
      state = MasterDataError(e.toString());
    }
  }
}
