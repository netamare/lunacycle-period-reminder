export interface SexualHealthCheckInRecord {
  id: string;
  userId: string;
  date: string;
  activityOccurred: boolean | null;
  protectionUsed: boolean | null;
  protectionMethods: string[] | null;
  contraceptionMethods: string[] | null;
  missedDoses: boolean | null;
  protectionFailure: boolean | null;
  emergencyContraceptionUsed: boolean | null;
  pregnancyConcern: boolean | null;
  possibleSpermExposure: boolean | null;
  pregnancyTestStatus: string | null;
  pregnancyIntention: string | null;
  painExperienced: boolean | null;
  painSeverity: number | null;
  painLocation: string | null;
  painTiming: string | null;
  painDurationMinutes: number | null;
  bleedingAfterActivity: boolean | null;
  recurringDiscomfort: boolean | null;
  symptoms: string[] | null;
  symptomOnsetDate: string | null;
  symptomSeverity: number | null;
  symptomDurationDays: number | null;
  desireLevel: number | null;
  desireChange: string | null;
  desireConcerns: boolean | null;
  desireFactors: string[] | null;
  emotionalComfort: number | null;
  emotions: string[] | null;
  anxietyLevel: number | null;
  feltSafe: boolean | null;
  relationshipConcerns: boolean | null;
  consentStatus: string | null;
  safetyConcern: boolean | null;
  safetyNotes: string | null;
  lastScreeningDate: string | null;
  screeningConcerns: boolean | null;
  interestedInTestingInfo: boolean | null;
  privateNotes: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface SexualHealthCheckInFilters {
  startDate?: string;
  endDate?: string;
  activityOccurred?: boolean;
  hasSymptoms?: boolean;
  consentStatus?: string;
  pregnancyConcern?: boolean;
}

export interface SymptomFrequency {
  symptom: string;
  count: number;
}

export interface MethodFrequency {
  method: string;
  count: number;
}

export interface SexualHealthSummary {
  totalCheckIns: number;
  totalActivityCheckIns: number;
  averageDesireLevel: number | null;
  averageEmotionalComfort: number | null;
  averagePainSeverity: number | null;
  painFrequency: number | null;
  commonSymptoms: SymptomFrequency[];
  protectionMethodFrequency: MethodFrequency[];
  contraceptionMethodFrequency: MethodFrequency[];
  emotionalPatterns: {
    emotionFrequency: { emotion: string; count: number }[];
    averageComfort: number | null;
    averageAnxiety: number | null;
    safetyConcernCount: number;
  };
  observationCounts: {
    desire: number;
    emotionalComfort: number;
    pain: number;
    symptoms: number;
    activity: number;
    contraception: number;
  };
}

export interface DesireTrendPoint {
  period: string;
  checkIns: number;
  averageDesireLevel: number | null;
  averageEmotionalComfort: number | null;
}

export interface SexualHealthAssociation {
  factor: string;
  factorValue: number;
  averageDesireLevel: number | null;
  averageEmotionalComfort: number | null;
  observations: number;
}

export interface SexualHealthPatterns {
  totalCheckIns: number;
  averageDesireLevel: number | null;
  averageEmotionalComfort: number | null;
  discomfortFrequency: number | null;
  commonSymptoms: SymptomFrequency[];
  desireTrends: DesireTrendPoint[];
  cyclePhasePatterns: {
    phase: string;
    checkIns: number;
    averageDesireLevel: number | null;
    averageEmotionalComfort: number | null;
    mostFrequentSymptoms: SymptomFrequency[];
  }[];
  cyclePhaseSource: 'estimated' | 'unavailable';
  associations: {
    stress: SexualHealthAssociation[];
    fatigue: SexualHealthAssociation[];
    sleep: SexualHealthAssociation[];
  };
  observationCounts: {
    desire: number;
    emotionalComfort: number;
    cyclePhased: number;
  };
  notes: string[];
}

export interface SexualHealthPreferencesRecord {
  userId: string;
  pregnancyIntention: string | null;
  aiPersonalizationEnabled: boolean;
  aiContextWindowDays: number;
  aiIncludePrivateNotes: boolean;
  screeningRemindersEnabled: boolean;
  createdAt: string;
  updatedAt: string;
}

export interface SexualHealthContextOptions {
  days?: number;
  concern?: string;
  includePrivateNotes?: boolean;
}

export interface SexualHealthContext {
  personalizationEnabled: boolean;
  recentCheckIn: Partial<SexualHealthCheckInRecord> | null;
  activityOccurred: boolean | null;
  averageDesireLevel: number | null;
  averageEmotionalComfort: number | null;
  reportedSymptoms: string[];
  recentTrackedSymptoms: {
    name: string;
    severity: number;
    date: string;
  }[];
  painReported: boolean | null;
  averagePainSeverity: number | null;
  protectionFailureReported: boolean | null;
  pregnancyConcernReported: boolean | null;
  consentStatus: string | null;
  safetyConcernReported: boolean | null;
  cyclePhase: string | null;
  cyclePhaseSource: 'estimated' | 'unavailable';
  includesPrivateNotes: boolean;
  dataAvailability: {
    checkInCount: number;
    periodDays: number;
    hasCycleData: boolean;
  };
  observationCounts: {
    desire: number;
    emotionalComfort: number;
    symptoms: number;
  };
}
