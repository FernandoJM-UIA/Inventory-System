import 'package:equatable/equatable.dart';

class AssetState extends Equatable {
  final bool isLoading;
  final String? errorMessage;

  const AssetState({
    this.isLoading = false,
    this.errorMessage,
  });

  AssetState copyWith({
    bool? isLoading,
    String? errorMessage,
  }) {
    return AssetState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [isLoading, errorMessage];
}
