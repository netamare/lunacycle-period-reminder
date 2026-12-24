import { Injectable } from '@nestjs/common';
import { PeriodSupportIntent } from '../enums/period-support-intent.enum';

const KEYWORD_MAP: { intent: PeriodSupportIntent; keywords: string[] }[] = [
  { intent: PeriodSupportIntent.LAST_PERIOD, keywords: ['last period', 'latest period', 'my period'] },
  { intent: PeriodSupportIntent.NEXT_PERIOD_PREDICTION, keywords: ['next period', 'when is my period', 'predicted period'] },
  { intent: PeriodSupportIntent.AVERAGE_CYCLE_LENGTH, keywords: ['average cycle', 'cycle length'] },
  { intent: PeriodSupportIntent.AVERAGE_PERIOD_DURATION, keywords: ['period duration', 'bleeding days', 'how long period'] },
  { intent: PeriodSupportIntent.OVULATION_PREDICTION, keywords: ['ovulation', 'ovulate'] },
  { intent: PeriodSupportIntent.FERTILE_WINDOW, keywords: ['fertile', 'fertility'] },
  { intent: PeriodSupportIntent.CURRENT_CYCLE_PHASE, keywords: ['cycle phase', 'current phase', 'what phase'] },
  { intent: PeriodSupportIntent.CYCLE_HISTORY, keywords: ['cycle history', 'previous periods', 'history'] },
  { intent: PeriodSupportIntent.CYCLE_REGULARITY, keywords: ['regularity', 'regular', 'irregular'] },
  { intent: PeriodSupportIntent.LATE_PERIOD, keywords: ['late period', 'late', 'delayed'] },
  { intent: PeriodSupportIntent.MISSED_PERIOD, keywords: ['missed period', 'missed'] },
  { intent: PeriodSupportIntent.PERIOD_TRENDS, keywords: ['trends', 'pattern change'] },
  { intent: PeriodSupportIntent.PERIOD_SYMPTOMS, keywords: ['symptoms', 'cramps', 'headache'] },
];

@Injectable()
export class IntentDetectionService {
  detect(text: string): PeriodSupportIntent {
    const lower = text.toLowerCase();
    for (const entry of KEYWORD_MAP) {
      if (entry.keywords.some((k) => lower.includes(k))) {
        return entry.intent;
      }
    }
    return PeriodSupportIntent.GENERAL_PERIOD_QUESTION;
  }
}
