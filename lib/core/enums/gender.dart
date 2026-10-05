/// Biological sex identifier for Mifflin-St Jeor BMR calculation.
enum Gender {
  male,
  female;

  String get label {
    switch (this) {
      case Gender.male:
        return 'Male';
      case Gender.female:
        return 'Female';
    }
  }
}
