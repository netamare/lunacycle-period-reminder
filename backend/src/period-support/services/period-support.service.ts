import { Injectable, NotFoundException } from '@nestjs/common';
import { PeriodSupportContextService } from './period-context.service';
import { CycleAnalyticsService } from './cycle-analytics.service';
import { IntentDetectionService } from './intent-detection.service';
import { QuestionEngineService } from './question-engine.service';
import { PeriodPatternService } from './period-pattern.service';
import { ConversationStateService } from './conversation-state.service';
import { PredictionService } from '../../cycle/prediction.service';
import {
  PeriodSupportIntent,
  PeriodSupportStatus,
} from '../enums/period-support-intent.enum';
import {
  PeriodSupportResponse,
  PeriodSupportOption,
  LastPeriodInfo,
  PredictionInfo,
} from '../interfaces/period-support.interface';
import { CycleRecord } from '../../cycle/interfaces/cycle.interface';

@Injectable()
export class PeriodSupportService {
  constructor(
    private readonly context: PeriodSupportContextService,
    private readonly analytics: CycleAnalyticsService,
    private readonly intentDetection: IntentDetectionService,
    private readonly questions: QuestionEngineService,
    private readonly patternService: PeriodPatternService,
    private readonly conversation: ConversationStateService,
    private readonly prediction: PredictionService,
  ) {}

  options(): PeriodSupportOption[] {
    return [
      { key: PeriodSupportIntent.LAST_PERIOD, label: 'My Last Period', description: 'View your most recent period details.' },
      { key: PeriodSupportIntent.NEXT_PERIOD_PREDICTION, label: 'Next Period Prediction', description: 'Estimate your next period date.' },
      { key: PeriodSupportIntent.AVERAGE_CYCLE_LENGTH, label: 'Average Cycle Length', description: 'Your average cycle length statistics.' },
      { key: PeriodSupportIntent.AVERAGE_PERIOD_DURATION, label: 'Average Period Duration', description: 'Your average bleeding days.' },
      { key: PeriodSupportIntent.OVULATION_PREDICTION, label: 'Ovulation Prediction', description: 'Estimated ovulation date.' },
      { key: PeriodSupportIntent.FERTILE_WINDOW, label: 'Fertile Window', description: 'Estimated fertile window.' },
      { key: PeriodSupportIntent.CURRENT_CYCLE_PHASE, label: 'Current Cycle Phase', description: 'Your current cycle phase.' },
      { key: PeriodSupportIntent.CYCLE_HISTORY, label: 'Cycle History', description: 'Review previous cycles.' },
      { key: PeriodSupportIntent.CYCLE_REGULARITY, label: 'Cycle Regularity', description: 'How regular your cycles are.' },
      { key: PeriodSupportIntent.LATE_PERIOD, label: 'Late or Missed Period', description: 'Analyze a late period.' },
      { key: PeriodSupportIntent.PERIOD_TRENDS, label: 'Period Trends', description: 'Changes over time.' },
      { key: PeriodSupportIntent.PERIOD_SYMPTOMS, label: 'Period Symptoms', description: 'Symptom patterns.' },
      { key: PeriodSupportIntent.GENERAL_PERIOD_QUESTION, label: 'Ask Luna AI', description: 'Ask a free-text question.' },
    ];
  }

  async summary(userId: string): Promise<Record<string, unknown>> {
    const ctx = await this.context.buildContext(userId);
    return {
      analytics: ctx.analytics,
      lastPeriod: ctx.lastPeriod,
      recordsCount: ctx.records.length,
    };
  }

  async predictions(userId: string): Promise<Record<string, unknown>> {
    const ctx = await this.context.buildContext(userId);
    const preds = this.prediction.calculatePredictions(ctx.records);
    return preds as unknown as Record<string, unknown>;
  }

  async getPatterns(userId: string): Promise<Record<string, unknown>> {
    const ctx = await this.context.buildContext(userId);
    const patternResult = this.patternService.analyze(ctx.records);
    return {
      patterns: patternResult.patterns,
      recordsCount: ctx.records.length,
    };
  }

  async createSession(userId: string): Promise<{ id: string }> {
    const session = this.conversation.create(userId);
    return { id: session.id };
  }

  async getSession(userId: string, sessionId: string) {
    const session = this.conversation.get(sessionId);
    if (!session || session.userId !== userId) {
      throw new NotFoundException('Session not found');
    }
    return session;
  }

  async listSessions(userId: string) {
    return this.conversation.list(userId);
  }

  async deleteSession(userId: string, sessionId: string): Promise<void> {
    const ok = this.conversation.delete(sessionId, userId);
    if (!ok) throw new NotFoundException('Session not found');
  }

  async processMessage(
    userId: string,
    sessionId: string,
    message: string,
    selectedOption?: string,
  ): Promise<PeriodSupportResponse> {
    const session = this.conversation.get(sessionId);
    if (!session || session.userId !== userId) {
      throw new NotFoundException('Session not found');
    }

    session.status = PeriodSupportStatus.INTENT_DETECTED;
    this.conversation.addMessage(session, 'user', message);

    let intent: PeriodSupportIntent;
    if (selectedOption && Object.values(PeriodSupportIntent).includes(selectedOption as PeriodSupportIntent)) {
      intent = selectedOption as PeriodSupportIntent;
    } else {
      intent = this.intentDetection.detect(message);
    }
    session.selectedIntent = intent;
    session.status = PeriodSupportStatus.CONTEXT_RETRIEVED;

    const ctx = await this.context.buildContext(userId);
    const records = ctx.records;

    // Handle follow-up answer if session waiting
    // (answers handled separately)

    session.status = PeriodSupportStatus.CALCULATING;

    const hasCycleData = records.length >= 2;
    const followUp = this.questions.questionFor(intent, hasCycleData);

    // If insufficient data and follow-up question exists, return waiting
    if (followUp && records.length < 2 && intent === PeriodSupportIntent.NEXT_PERIOD_PREDICTION) {
      session.status = PeriodSupportStatus.WAITING_FOR_USER_INPUT;
      const response: PeriodSupportResponse = {
        success: true,
        sessionId: session.id,
        intent,
        status: session.status,
        message: 'I need a bit more information to estimate your next period.',
        data: { recordsCount: records.length },
        followUpQuestion: followUp,
        suggestedActions: [],
      };
      this.conversation.addMessage(session, 'assistant', response.message);
      this.conversation.update(session);
      return response;
    }

    // Build data + message per intent
    const { message: msg, data } = this.buildIntentResponse(intent, ctx, records);
    session.status = PeriodSupportStatus.COMPLETED;
    const response: PeriodSupportResponse = {
      success: true,
      sessionId: session.id,
      intent,
      status: session.status,
      message: msg,
      data,
      followUpQuestion: null,
      suggestedActions: this.suggestedActions(intent),
    };
    this.conversation.addMessage(session, 'assistant', msg);
    this.conversation.update(session);
    return response;
  }

  async submitAnswer(
    userId: string,
    sessionId: string,
    questionId: string,
    answer: string,
  ): Promise<PeriodSupportResponse> {
    const session = this.conversation.get(sessionId);
    if (!session || session.userId !== userId) {
      throw new NotFoundException('Session not found');
    }
    this.conversation.addAnswer(session, questionId, answer, 'text');
    session.status = PeriodSupportStatus.COMPLETED;
    const msg = 'Thank you. I will use that information for this response.';
    this.conversation.addMessage(session, 'assistant', msg);
    this.conversation.update(session);
    return {
      success: true,
      sessionId: session.id,
      intent: session.selectedIntent,
      status: session.status,
      message: msg,
      data: { answerRecorded: true },
      followUpQuestion: null,
      suggestedActions: [],
    };
  }

  private buildIntentResponse(
    intent: PeriodSupportIntent,
    ctx: { records: CycleRecord[]; symptoms: { name: string; date: string }[]; analytics: any; lastPeriod: LastPeriodInfo },
    records: CycleRecord[],
  ): { message: string; data: Record<string, unknown> } {
    const analytics = ctx.analytics;
    const lastPeriod = ctx.lastPeriod;

    switch (intent) {
      case PeriodSupportIntent.LAST_PERIOD: {
        if (!lastPeriod.startDate) {
          return { message: 'I do not have a recorded period yet.', data: { lastPeriod } };
        }
        const ongoing = lastPeriod.periodOngoing
          ? 'Your period appears to be ongoing.'
          : '';
        return {
          message: `Your last period started on ${lastPeriod.startDate}${lastPeriod.endDate ? ' and ended on ' + lastPeriod.endDate : ''}. ${ongoing}`.trim(),
          data: { lastPeriod },
        };
      }
      case PeriodSupportIntent.NEXT_PERIOD_PREDICTION: {
        const preds = this.prediction.calculatePredictions(records);
        if (!preds.predictedNextPeriodStart) {
          return {
            message: 'I do not have enough cycle history to estimate your next period yet. You can add previous period dates or provide your usual cycle length.',
            data: { prediction: preds },
          };
        }
        const daysRemaining = this.daysBetweenToday(preds.predictedNextPeriodStart);
        return {
          message: `Your next period is estimated to start around ${preds.predictedNextPeriodStart}. This is an estimate, not a guaranteed date.`,
          data: {
            prediction: {
              estimatedNextPeriod: preds.predictedNextPeriodStart,
              estimatedWindowStart: preds.predictedNextPeriodStart,
              estimatedWindowEnd: preds.predictedNextPeriodStart,
              averageCycleLength: preds.averageCycleLength,
              cyclesAnalyzed: records.length,
              reliability: preds.predictionStatus,
              daysRemaining,
            },
          },
        };
      }
      case PeriodSupportIntent.AVERAGE_CYCLE_LENGTH: {
        return {
          message: `Your average cycle length is ${analytics.averageCycleLength ? Math.round(analytics.averageCycleLength) : 'unknown'} days, based on ${analytics.validCycleCount} cycles.`,
          data: { analytics },
        };
      }
      case PeriodSupportIntent.AVERAGE_PERIOD_DURATION: {
        return {
          message: `Your average period duration is ${analytics.averagePeriodDuration ? Math.round(analytics.averagePeriodDuration) : 'unknown'} days.`,
          data: { analytics },
        };
      }
      case PeriodSupportIntent.OVULATION_PREDICTION: {
        const preds = this.prediction.calculatePredictions(records);
        if (!preds.estimatedOvulationDate) {
          return { message: 'I do not have enough data to estimate ovulation.', data: { prediction: preds } };
        }
        return {
          message: `Estimated ovulation date is around ${preds.estimatedOvulationDate}. Calendar-based estimates are uncertain.`,
          data: { prediction: preds },
        };
      }
      case PeriodSupportIntent.FERTILE_WINDOW: {
        const preds = this.prediction.calculatePredictions(records);
        if (!preds.fertileWindowStart) {
          return { message: 'I do not have enough data to estimate a fertile window.', data: { prediction: preds } };
        }
        return {
          message: `Estimated fertile window: ${preds.fertileWindowStart} to ${preds.fertileWindowEnd}. This is not a reliable contraception method.`,
          data: { prediction: preds },
        };
      }
      case PeriodSupportIntent.CURRENT_CYCLE_PHASE: {
        const info = this.prediction.getCurrentCycleInfo(records);
        return {
          message: `You are on cycle day ${info.currentCycleDay ?? 'unknown'}. Estimated phase: ${info.phase ?? 'unknown'}.`,
          data: { currentCycle: info },
        };
      }
      case PeriodSupportIntent.CYCLE_HISTORY: {
        return {
          message: `You have ${records.length} recorded periods.`,
          data: { records: records.slice(0, 20) },
        };
      }
      case PeriodSupportIntent.CYCLE_REGULARITY: {
        const variability = analytics.cycleVariability;
        let assessment = 'Insufficient data for assessment.';
        if (variability !== null) {
          assessment = variability < 4 ? 'Your cycles appear relatively consistent.' : 'Your cycles show noticeable variation.';
        }
        return { message: assessment, data: { variability, recordsCount: records.length } };
      }
      case PeriodSupportIntent.LATE_PERIOD:
      case PeriodSupportIntent.MISSED_PERIOD: {
        const preds = this.prediction.calculatePredictions(records);
        let msg = 'I could not find a predicted period date.';
        if (preds.predictedNextPeriodStart) {
          const days = this.daysBetweenToday(preds.predictedNextPeriodStart);
          if (days !== null && days < 0) {
            msg = `Your estimated period date ${preds.predictedNextPeriodStart} has passed by ${Math.abs(days)} days.`;
          } else if (days !== null) {
            msg = `Your next period is estimated in ${days} days.`;
          }
        }
        return { message: msg, data: { prediction: preds } };
      }
      case PeriodSupportIntent.PERIOD_TRENDS: {
        const p = this.patternService.analyze(records);
        return { message: p.patterns.join(' '), data: { patterns: p.patterns } };
      }
      case PeriodSupportIntent.PERIOD_SYMPTOMS: {
        return {
          message: `I found ${ctx.symptoms.length} recent symptom records. Symptom patterns are shown from your records.`,
          data: { symptoms: ctx.symptoms },
        };
      }
      default: {
        return {
          message: 'I can help with your period and cycle questions. Choose an option or ask a question.',
          data: {},
        };
      }
    }
  }

  private daysBetweenToday(dateString: string): number | null {
    try {
      const today = new Date().toISOString().slice(0, 10);
      const ms = new Date(dateString + 'T00:00:00Z').getTime() - new Date(today + 'T00:00:00Z').getTime();
      return Math.round(ms / 86400000);
    } catch {
      return null;
    }
  }

  private suggestedActions(intent: PeriodSupportIntent): string[] {
    const actions: string[] = [];
    if (intent !== PeriodSupportIntent.CYCLE_HISTORY) actions.push('VIEW_CYCLE_HISTORY');
    if (intent !== PeriodSupportIntent.NEXT_PERIOD_PREDICTION) actions.push('VIEW_NEXT_PERIOD_PREDICTION');
    return actions;
  }
}
