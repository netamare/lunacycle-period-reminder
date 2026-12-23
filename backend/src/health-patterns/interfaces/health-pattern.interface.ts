export interface HealthPatternRecord {
  id: string;
  userId: string;
  date: string;
  primaryMood: string | null;
  emotions: string[] | null;
  moodIntensity: number | null;
  wellbeingScore: number | null;
  stressLevel: number | null;
  anxietyLevel: number | null;
  sleepHours: number | null;
  sleepQuality: number | null;
  energyLevel: number | null;
  fatigueLevel: number | null;
  stressTriggers: string[] | null;
  focusLevel: number | null;
  motivationLevel: number | null;
  waterIntakeLiters: number | null;
  activityType: string | null;
  activityMinutes: number | null;
  journal: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface HealthPatternFilters {
  primaryMood?: string;
  startDate?: string;
  endDate?: string;
}

export interface HealthPatternSummary {
  totalCheckIns: number;
  averageStress: number | null;
  averageAnxiety: number | null;
  averageWellbeing: number | null;
  averageSleepHours: number | null;
  averageSleepQuality: number | null;
  averageEnergy: number | null;
  averageFatigue: number | null;
  mostFrequentMood: string | null;
  emotionFrequency: { emotion: string; count: number }[];
  triggerFrequency: { trigger: string; count: number }[];
  observationCounts?: Record<string, number>;
}

export interface HealthPatternTrendPoint {
  period: string;
  checkIns: number;
  averageStress: number | null;
  averageSleepHours: number | null;
  averageEnergy: number | null;
  averageAnxiety?: number | null;
  averageFatigue?: number | null;
  averageWellbeing?: number | null;
}

export interface HealthPatternTrends {
  period: 'daily' | 'weekly' | 'monthly';
  data: HealthPatternTrendPoint[];
}

export interface CyclePhasePattern {
  phase: string;
  checkIns: number;
  averageStress: number | null;
  averageAnxiety: number | null;
  averageEnergy: number | null;
  averageFatigue: number | null;
  averageSleepHours: number | null;
  averageWellbeing: number | null;
  mostFrequentEmotions: { emotion: string; count: number }[];
}

export interface CyclePatternsResult {
  data: CyclePhasePattern[];
  phaseSource: 'estimated' | 'recorded' | 'unavailable';
  insufficientData: boolean;
}

export interface HealthContextOptions {
  days?: number;
  includeJournal?: boolean;
}

export interface ChatbotHealthContext {
  recentCheckIn: Partial<HealthPatternRecord> | null;
  recentPatterns: {
    averageStress: number | null;
    averageSleepHours: number | null;
    averageEnergy: number | null;
    mostFrequentMood: string | null;
    commonTriggers: string[];
  };
  dataAvailability: {
    checkInCount: number;
    periodDays: number;
  };
}