import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/enums/enums.dart';
import '../../../body/data/body_repository.dart';
import '../../data/diet_goal_repository.dart';

/// Holds the active calorie target, or the absence of one — which is what
/// sends a first-time user to the goal screen.
@injectable
class DietGoalCubit extends Cubit<DietGoalState> {
  DietGoalCubit(this._repository, this._bodyRepository)
      : super(const DietGoalState());

  final DietGoalRepository _repository;
  final BodyRepository _bodyRepository;
  StreamSubscription<DietGoalEntry?>? _sub;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true));
    await _sub?.cancel();
    _sub = _repository.watchActive().listen((goal) {
      emit(DietGoalState(goal: goal, isLoading: false, isLoaded: true));
    });
  }

  Future<double?> latestBodyweightKg() async {
    try {
      return await _bodyRepository.latestBodyweightKg();
    } catch (_) {
      return null;
    }
  }

  Future<void> save({
    required GoalDirection direction,
    required int maintenanceCalories,
    required int targetCalories,
    required ActivityLevel activity,
    required double weightKg,
    required double heightCm,
    required int age,
    required Gender gender,
  }) {
    return _repository.save(
      direction: direction,
      maintenanceCalories: maintenanceCalories,
      targetCalories: targetCalories,
      activity: activity,
      weightKg: weightKg,
      heightCm: heightCm,
      age: age,
      gender: gender,
    );
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}

class DietGoalState extends Equatable {
  const DietGoalState({
    this.goal,
    this.isLoading = false,
    this.isLoaded = false,
  });

  final DietGoalEntry? goal;
  final bool isLoading;

  /// True once the first read has come back — without it the UI can't tell
  /// "no goal set" from "not asked yet", and would flash the setup screen at
  /// someone who already has a target.
  final bool isLoaded;

  bool get hasGoal => goal != null;

  DietGoalState copyWith({
    DietGoalEntry? goal,
    bool? isLoading,
    bool? isLoaded,
  }) {
    return DietGoalState(
      goal: goal ?? this.goal,
      isLoading: isLoading ?? this.isLoading,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }

  @override
  List<Object?> get props => [goal, isLoading, isLoaded];
}
