import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/database/app_database.dart';
import '../../data/template_repository.dart';

/// Reactive list of routine templates with per-template exercise counts.
@injectable
class TemplateListCubit extends Cubit<TemplateListState> {
  TemplateListCubit(this._repository) : super(const TemplateListState()) {
    _templatesSub = _repository.watchTemplates().listen((templates) {
      _templates = templates;
      _emit();
    });
    _countsSub = _repository.watchExerciseCounts().listen((counts) {
      _counts = counts;
      _emit();
    });
  }

  final TemplateRepository _repository;
  late final StreamSubscription<List<RoutineTemplate>> _templatesSub;
  late final StreamSubscription<Map<String, int>> _countsSub;

  List<RoutineTemplate> _templates = const [];
  Map<String, int> _counts = const {};

  void _emit() => emit(TemplateListState(
        templates: _templates,
        exerciseCounts: _counts,
        loading: false,
      ));

  Future<void> duplicate(String id) => _repository.duplicateTemplate(id);

  Future<void> delete(String id) => _repository.deleteTemplate(id);

  @override
  Future<void> close() {
    _templatesSub.cancel();
    _countsSub.cancel();
    return super.close();
  }
}

class TemplateListState extends Equatable {
  const TemplateListState({
    this.templates = const [],
    this.exerciseCounts = const {},
    this.loading = true,
  });

  final List<RoutineTemplate> templates;
  final Map<String, int> exerciseCounts;
  final bool loading;

  int countFor(String templateId) => exerciseCounts[templateId] ?? 0;

  @override
  List<Object?> get props => [templates, exerciseCounts, loading];
}
