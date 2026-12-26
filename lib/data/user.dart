enum Gender {
  male('Male'),
  female('Female'),
  other('Other or rather not say');

  const Gender(this.label);
  final String label;
}

enum Training {
  gym('Gym'),
  yoga('Yoga'),
  both('Both');

  const Training(this.label);
  final String label;
}

enum AgeBand { young, child, teen, youth, adult, mid, senior }

int ageOn(DateTime born, DateTime day) {
  var a = day.year - born.year;
  if (day.month < born.month || (day.month == born.month && day.day < born.day)) a--;
  return a;
}

/// The date if it exists and is not in the future.
DateTime? validBirthDate(int? day, int? month, int? year, {DateTime? now}) {
  if (day == null || month == null || year == null) return null;
  final d = DateTime(year, month, day);
  return d.month != month || d.isAfter(now ?? DateTime.now()) ? null : d;
}

class UserProfile {
  const UserProfile({
    required this.name,
    required this.gender,
    required this.born,
    required this.cm,
    required this.kg,
    required this.level,
    required this.kind,
  });

  final String name;
  final Gender gender;
  final DateTime born;
  final int cm;

  /// Null when the person chose not to say.
  final int? kg;

  /// 0 beginner, 1 intermediate, 2 pro.
  final int level;
  final Training kind;

  int get age => ageOn(born, DateTime.now());

  AgeBand get band => switch (age) {
        < 10 => AgeBand.young,
        < 13 => AgeBand.child,
        < 16 => AgeBand.teen,
        < 18 => AgeBand.youth,
        < 50 => AgeBand.adult,
        < 65 => AgeBand.mid,
        _ => AgeBand.senior,
      };

  /// Adults with a high weight for their height get kinder cardio.
  bool get needsLowImpact {
    final w = kg;
    return age >= 18 && w != null && w / (cm / 100 * cm / 100) >= 30;
  }

  UserProfile copyWith({
    String? name,
    Gender? gender,
    DateTime? born,
    int? cm,
    int? kg,
    int? level,
    Training? kind,
  }) =>
      UserProfile(
        name: name ?? this.name,
        gender: gender ?? this.gender,
        born: born ?? this.born,
        cm: cm ?? this.cm,
        kg: kg ?? this.kg,
        level: level ?? this.level,
        kind: kind ?? this.kind,
      );

  Map<String, Object?> toJson() => {
        'name': name,
        'gender': gender.name,
        'born': born.toIso8601String().substring(0, 10),
        'cm': cm,
        'kg': kg,
        'level': level,
        'kind': kind.name,
      };

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        name: j['name'] as String,
        gender: Gender.values.byName(j['gender'] as String),
        born: DateTime.parse(j['born'] as String),
        cm: j['cm'] as int,
        kg: j['kg'] as int?,
        level: j['level'] as int,
        kind: Training.values.byName(j['kind'] as String),
      );
}
