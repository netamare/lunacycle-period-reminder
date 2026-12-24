import { PeriodSupportIntent, PeriodSupportStatus } from '../enums/period-support-intent.enum';

export interface PeriodSupportOption {
  key: PeriodSupportIntent;
  label: string;
  description: string;
}

export interface CycleAnalyticsResult {
  averageCycleLength: number | null;
  shortestCycle: number | null;
  longestCycle: number | null;
  medianCycleLength: number | null;
  recentCycleLengths: number[];
  cycleVariability: number | null;
  validCycleCount: number;
  averagePeriodDuration: number | null;
  shortestPeriod: number | null;
  longestPeriod: number | null;
  recentPeriodDurations: number[];
}

export interface LastPeriodInfo {
  startDate: string | null;
  endDate: string | null;
  durationDays: number | null;
  daysSinceStart: number | null;
  daysSinceEnd: number | null;
  flow: string | null;
  symptoms: string[];
  periodOngoing: boolean;
}

export interface PredictionInfo {
  estimatedNextPeriodStart: string | null;
  estimatedWindowStart: string | null;
  estimatedWindowEnd: string | null;
  averageCycleLength: number | null;
  cyclesAnalyzed: number;
  reliability: string;
  daysRemaining: number | null;
  estimatedOvulationDate: string | null;
  fertileWindowStart: string | null;
  fertileWindowEnd: string | null;
}

export interface FollowUpQuestion {
  id: string;
  type: 'number' | 'choice' | 'text';
  required: boolean;
  allowSkip: boolean;
  prompt: string;
  options?: string[];
}

export interface PeriodSupportResponse {
  success: boolean;
  sessionId: string | null;
  intent: PeriodSupportIntent | null;
  status: PeriodSupportStatus;
  message: string;
  data: Record<string, unknown>;
  followUpQuestion: FollowUpQuestion | null;
  suggestedActions: string[];
}

export interface PeriodSupportSession {
  id: string;
  userId: string;
  selectedIntent: PeriodSupportIntent | null;
  status: PeriodSupportStatus;
  messages: { role: 'user' | 'assistant'; content: string; createdAt: string }[];
  answers: { questionId: string; answer: string; answerType: string }[];
  createdAt: string;
  updatedAt: string;
}
