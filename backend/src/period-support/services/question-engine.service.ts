import { Injectable } from '@nestjs/common';
import { PeriodSupportIntent } from '../enums/period-support-intent.enum';
import { FollowUpQuestion } from '../interfaces/period-support.interface';

@Injectable()
export class QuestionEngineService {
  questionFor(intent: PeriodSupportIntent, hasCycleData: boolean): FollowUpQuestion | null {
    if (intent === PeriodSupportIntent.NEXT_PERIOD_PREDICTION && !hasCycleData) {
      return {
        id: 'usual_cycle_length',
        type: 'choice',
        required: false,
        allowSkip: true,
        prompt: 'What is your usual cycle length?',
        options: ['21-25 days', '26-30 days', '31-35 days', 'More than 35 days', 'I am not sure', 'Skip'],
      };
    }
    if (intent === PeriodSupportIntent.LATE_PERIOD) {
      return {
        id: 'recent_changes',
        type: 'choice',
        required: false,
        allowSkip: true,
        prompt: 'Have you recently experienced any significant changes?',
        options: ['Stress', 'Sleep changes', 'Illness', 'Medication changes', 'Travel', 'No major changes', 'Prefer not to answer'],
      };
    }
    return null;
  }
}
