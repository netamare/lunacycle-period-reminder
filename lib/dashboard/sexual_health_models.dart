/// Model and option maps for the sexual health module.
///
/// The backend keeps every sensitive field optional. The map based model keeps
/// that behaviour: values that are not set stay out of the request body.

/// Backend enum value -> display label.
const Map<String, String> shContraceptionMethods = {
  'condom': 'Condom',
  'birth_control_pill': 'Birth control pill',
  'implant': 'Implant',
  'iud': 'IUD',
  'injection': 'Injection',
  'patch': 'Patch',
  'vaginal_ring': 'Vaginal ring',
  'other': 'Other',
  'none': 'None',
  'prefer_not_to_say': 'Prefer not to say',
};

const Map<String, String> shPainLocations = {
  'pelvic': 'Pelvic',
  'abdominal': 'Abdominal',
  'vaginal': 'Vaginal',
  'vulvar': 'Vulvar',
  'lower_back': 'Lower back',
  'other': 'Other',
};

const Map<String, String> shPainTimings = {
  'before_activity': 'Before activity',
  'during_activity': 'During activity',
  'after_activity': 'After activity',
  'ongoing': 'Ongoing',
  'intermittent': 'Intermittent',
  'other': 'Other',
};

const Map<String, String> shDesireChanges = {
  'increased': 'Higher than usual',
  'decreased': 'Lower than usual',
  'unchanged': 'About the same',
  'fluctuating': 'Changes a lot',
};

const Map<String, String> shConsentStatuses = {
  'consensual': 'Consensual',
  'non_consensual': 'Not consensual',
  'unsure': 'Unsure',
  'prefer_not_to_say': 'Prefer not to say',
};

const Map<String, String> shPregnancyIntentions = {
  'trying_to_conceive': 'Trying to conceive',
  'avoiding_pregnancy': 'Avoiding pregnancy',
  'unsure': 'Unsure',
  'not_currently_concerned': 'Not currently concerned',
  'prefer_not_to_say': 'Prefer not to say',
};

const Map<String, String> shPregnancyTestStatuses = {
  'not_taken': 'Not taken',
  'negative': 'Negative',
  'positive': 'Positive',
  'awaiting_result': 'Waiting for a result',
  'prefer_not_to_say': 'Prefer not to say',
};

const Map<String, String> shEmotions = {
  'safe': 'Safe',
  'anxious': 'Anxious',
  'connected': 'Connected',
  'discomfort': 'Discomfort',
  'regret': 'Regret',
  'confident': 'Confident',
  'overwhelmed': 'Overwhelmed',
  'prefer_not_to_say': 'Prefer not to say',
};

const Map<String, String> shSymptoms = {
  'pelvic_pain': 'Pelvic pain',
  'dryness': 'Dryness',
  'itching': 'Itching',
  'burning': 'Burning',
  'unusual_discharge': 'Unusual discharge',
  'painful_urination': 'Painful urination',
  'bleeding': 'Bleeding',
  'irritation': 'Irritation',
  'other': 'Other',
};

const Map<String, String> shDesireFactors = {
  'stress': 'Stress',
  'sleep': 'Sleep',
  'fatigue': 'Fatigue',
  'medicine': 'Medicine',
  'relationship': 'Relationship',
  'body_image': 'Body image',
  'other': 'Other',
};

const Map<String, String> shConcerns = {
  'pregnancy_concern': 'Pregnancy concern',
  'protection_failure': 'Protection failure',
  'sexual_health_symptoms': 'Sexual health symptoms',
  'pain_or_discomfort': 'Pain or discomfort',
  'change_in_desire': 'Change in desire',
  'emotional_concern': 'Emotional concern',
  'sti_screening_concern': 'Screening concern',
  'consent_and_safety': 'Consent and safety',
};

String shLabel(Map<String, String> options, Object? value) {
  if (value == null) return 'Not set';
  final key = value.toString();
  return options[key] ?? key.replaceAll('_', ' ');
}

String? shDateOnly(DateTime? value) {
  if (value == null) return null;
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '${value.year}-$month-$day';
}

/// Fields the create and update endpoints accept. `date` is handled on its own.
const Set<String> shWritableFields = {
  'activityOccurred',
  'protectionUsed',
  'protectionMethods',
  'contraceptionMethods',
  'missedDoses',
  'protectionFailure',
  'emergencyContraceptionUsed',
  'pregnancyConcern',
  'possibleSpermExposure',
  'pregnancyTestStatus',
  'pregnancyIntention',
  'painExperienced',
  'painSeverity',
  'painLocation',
  'painTiming',
  'painDurationMinutes',
  'bleedingAfterActivity',
  'recurringDiscomfort',
  'symptoms',
  'symptomOnsetDate',
  'symptomSeverity',
  'symptomDurationDays',
  'desireLevel',
  'desireChange',
  'desireConcerns',
  'desireFactors',
  'emotionalComfort',
  'emotions',
  'anxietyLevel',
  'feltSafe',
  'relationshipConcerns',
  'consentStatus',
  'safetyConcern',
  'safetyNotes',
  'lastScreeningDate',
  'screeningConcerns',
  'interestedInTestingInfo',
  'privateNotes',
};

/// One sexual health check-in. A thin wrapper around the JSON from the backend.
class SexualHealthCheckIn {
  SexualHealthCheckIn(Map<String, dynamic> raw)
    : raw = Map<String, dynamic>.unmodifiable(raw);

  SexualHealthCheckIn.empty(String date) : this({'date': date});

  final Map<String, dynamic> raw;

  String? get id => raw['id']?.toString();

  String get date => (raw['date'] ?? '').toString();

  DateTime get dateValue {
    final parsed = DateTime.tryParse(date);
    return parsed == null
        ? DateTime.now()
        : DateTime(parsed.year, parsed.month, parsed.day);
  }

  bool? _bool(String key) {
    final value = raw[key];
    return value is bool ? value : null;
  }

  int? _int(String key) {
    final value = raw[key];
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  String? _str(String key) {
    final value = raw[key];
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  List<String> _list(String key) {
    final value = raw[key];
    if (value is List) return value.map((e) => e.toString()).toList();
    return const [];
  }

  bool? get activityOccurred => _bool('activityOccurred');
  bool? get protectionUsed => _bool('protectionUsed');
  List<String> get protectionMethods => _list('protectionMethods');
  List<String> get contraceptionMethods => _list('contraceptionMethods');
  bool? get missedDoses => _bool('missedDoses');
  bool? get protectionFailure => _bool('protectionFailure');
  bool? get emergencyContraceptionUsed => _bool('emergencyContraceptionUsed');
  bool? get pregnancyConcern => _bool('pregnancyConcern');
  bool? get possibleSpermExposure => _bool('possibleSpermExposure');
  String? get pregnancyTestStatus => _str('pregnancyTestStatus');
  String? get pregnancyIntention => _str('pregnancyIntention');
  bool? get painExperienced => _bool('painExperienced');
  int? get painSeverity => _int('painSeverity');
  String? get painLocation => _str('painLocation');
  String? get painTiming => _str('painTiming');
  int? get painDurationMinutes => _int('painDurationMinutes');
  bool? get bleedingAfterActivity => _bool('bleedingAfterActivity');
  bool? get recurringDiscomfort => _bool('recurringDiscomfort');
  List<String> get symptoms => _list('symptoms');
  String? get symptomOnsetDate => _str('symptomOnsetDate');
  int? get symptomSeverity => _int('symptomSeverity');
  int? get symptomDurationDays => _int('symptomDurationDays');
  int? get desireLevel => _int('desireLevel');
  String? get desireChange => _str('desireChange');
  bool? get desireConcerns => _bool('desireConcerns');
  List<String> get desireFactors => _list('desireFactors');
  int? get emotionalComfort => _int('emotionalComfort');
  List<String> get emotions => _list('emotions');
  int? get anxietyLevel => _int('anxietyLevel');
  bool? get feltSafe => _bool('feltSafe');
  bool? get relationshipConcerns => _bool('relationshipConcerns');
  String? get consentStatus => _str('consentStatus');
  bool? get safetyConcern => _bool('safetyConcern');
  String? get safetyNotes => _str('safetyNotes');
  String? get lastScreeningDate => _str('lastScreeningDate');
  bool? get screeningConcerns => _bool('screeningConcerns');
  bool? get interestedInTestingInfo => _bool('interestedInTestingInfo');
  String? get privateNotes => _str('privateNotes');

  /// True when the check-in has severe pain or severe symptoms.
  bool get hasUrgentSymptoms =>
      (painSeverity ?? 0) >= 8 || (symptomSeverity ?? 0) >= 8;

  /// True when the check-in reports a non-consensual event or a safety concern.
  bool get needsSupport =>
      consentStatus == 'non_consensual' || safetyConcern == true;

  /// Builds the request body. Empty or null values are left out.
  ///
  /// When [original] is given, a field that was set before and is now empty is
  /// sent as `null`, so the backend clears it.
  Map<String, dynamic> toJson({SexualHealthCheckIn? original}) {
    final out = <String, dynamic>{'date': date};
    for (final entry in raw.entries) {
      final key = entry.key;
      if (!shWritableFields.contains(key)) continue;
      final value = entry.value;
      if (value == null) continue;
      if (value is String && value.trim().isEmpty) continue;
      if (value is List && value.isEmpty) continue;
      out[key] = value is String ? value.trim() : value;
    }
    if (original != null) {
      for (final key in shWritableFields) {
        if (!out.containsKey(key) && original.raw[key] != null) {
          out[key] = null;
        }
      }
    }
    return out;
  }
}

/// Filters shared by the history, summary and patterns requests.
typedef SexualHealthFilters = ({
  String? startDate,
  String? endDate,
  bool? activityOccurred,
  bool? hasSymptoms,
  bool? pregnancyConcern,
  String? consentStatus,
});

const SexualHealthFilters shNoFilters = (
  startDate: null,
  endDate: null,
  activityOccurred: null,
  hasSymptoms: null,
  pregnancyConcern: null,
  consentStatus: null,
);

Map<String, String> shFilterQuery(SexualHealthFilters filters) => {
  if (filters.startDate != null) 'startDate': filters.startDate!,
  if (filters.endDate != null) 'endDate': filters.endDate!,
  if (filters.activityOccurred != null)
    'activityOccurred': '${filters.activityOccurred}',
  if (filters.hasSymptoms != null) 'hasSymptoms': '${filters.hasSymptoms}',
  if (filters.pregnancyConcern != null)
    'pregnancyConcern': '${filters.pregnancyConcern}',
  if (filters.consentStatus != null) 'consentStatus': filters.consentStatus!,
};
