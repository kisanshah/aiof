import 'package:equatable/equatable.dart';

/// Single day snapshot for weekly adherence tracking.
class DayAdherence extends Equatable {
  const DayAdherence({
    required this.date,
    required this.dayLabel,
    required this.calories,
    required this.protein,
    required this.isLogged,
    required this.isTargetMet,
  });

  final DateTime date;
  final String dayLabel; // e.g. "Mon"
  final int calories;
  final double protein;
  final bool isLogged;
  final bool isTargetMet;

  @override
  List<Object?> get props => [date, dayLabel, calories, protein, isLogged, isTargetMet];
}

/// 7-day rolling adherence summary and calorie banking.
class WeeklyAdherence extends Equatable {
  const WeeklyAdherence({
    required this.days,
    required this.targetCalories,
    required this.targetProtein,
    required this.averageCalories,
    required this.averageProtein,
    required this.streakDays,
  });

  final List<DayAdherence> days;
  final int targetCalories;
  final int targetProtein;
  final int averageCalories;
  final double averageProtein;
  final int streakDays;

  /// Percentage of logged days where targets were met within tolerance.
  double get complianceRate {
    final loggedDays = days.where((d) => d.isLogged).toList();
    if (loggedDays.isEmpty) return 0.0;
    final metDays = loggedDays.where((d) => d.isTargetMet).length;
    return metDays / loggedDays.length;
  }

  /// Weekly net calorie balance compared to 7-day target (banking metric).
  int get netCalorieDifference {
    final loggedCount = days.where((d) => d.isLogged).length;
    if (loggedCount == 0) return 0;
    return (averageCalories - targetCalories) * loggedCount;
  }

  @override
  List<Object?> get props => [
        days,
        targetCalories,
        targetProtein,
        averageCalories,
        averageProtein,
        streakDays,
      ];
}
