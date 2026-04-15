import 'package:equatable/equatable.dart';

class MapState extends Equatable {
  const MapState({
    this.isInitializing = true,
    this.isOffline = false,
    this.isWarmingUp = false,
    this.lastError,
  });

  static const Object _unset = Object();

  final bool isInitializing;
  final bool isOffline;
  final bool isWarmingUp;
  final String? lastError;

  MapState copyWith({
    bool? isInitializing,
    bool? isOffline,
    bool? isWarmingUp,
    Object? lastError = _unset,
  }) {
    return MapState(
      isInitializing: isInitializing ?? this.isInitializing,
      isOffline: isOffline ?? this.isOffline,
      isWarmingUp: isWarmingUp ?? this.isWarmingUp,
      lastError: lastError == _unset ? this.lastError : lastError as String?,
    );
  }

  @override
  List<Object?> get props => [isInitializing, isOffline, isWarmingUp, lastError];
}
