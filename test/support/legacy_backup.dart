import 'dart:convert';
import 'dart:typed_data';

Uint8List emptyLegacyBackup(int version) => Uint8List.fromList(
  utf8.encode(
    jsonEncode({
      'schemaVersion': version,
      'data': {
        'userProfiles': [],
        'exercises': [],
        'workoutSessions': [],
        'setsLog': [],
        'moodEntries': [],
        'measurements': [],
        'fitnessTestResults': [],
        'personalRecords': [],
        'workoutPlans': [],
        if (version >= 2) 'exerciseFavorites': [],
        if (version >= 3) 'healthSamples': [],
      },
    }),
  ),
);
