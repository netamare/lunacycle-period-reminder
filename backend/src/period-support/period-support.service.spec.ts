import { jest } from '@jest/globals';
import { NotFoundException } from '@nestjs/common';
import { PeriodSupportService } from './services/period-support.service';
import { CycleAnalyticsService } from './services/cycle-analytics.service';
import { IntentDetectionService } from './services/intent-detection.service';
import { QuestionEngineService } from './services/question-engine.service';
import { PeriodPatternService } from './services/period-pattern.service';
import { ConversationStateService } from './services/conversation-state.service';
import { PredictionService } from '../cycle/prediction.service';
import { CycleRecord } from '../cycle/interfaces/cycle.interface';
import { PeriodSupportIntent } from './enums/period-support-intent.enum';

const record = (start: string, end: string | null): CycleRecord => ({
  id: start,
  userId: 'user-1',
  startDate: start,
  endDate: end,
  flow: 'medium',
  createdAt: start,
  updatedAt: start,
});

describe('PeriodSupportService', () => {
  let service: PeriodSupportService;
  let context: { buildContext: jest.Mock };
  let conversation: ConversationStateService;

  beforeEach(() => {
    const prediction = new PredictionService();
    const analytics = new CycleAnalyticsService(prediction);
    context = { buildContext: jest.fn() };
    conversation = new ConversationStateService();
    service = new PeriodSupportService(
      context as any,
      analytics,
      new IntentDetectionService(),
      new QuestionEngineService(),
      new PeriodPatternService(),
      conversation,
      prediction,
    );
  });

  const ctx = (records: CycleRecord[]) => ({
    records,
    symptoms: [],
    analytics: new CycleAnalyticsService(new PredictionService()).analyze(records),
    lastPeriod: new CycleAnalyticsService(new PredictionService()).lastPeriod(records),
  });

  it('lists all period support options', () => {
    const options = service.options();
    expect(options.length).toBe(13);
    expect(options.map((o) => o.key)).toContain(PeriodSupportIntent.LAST_PERIOD);
  });

  it('answers last period directly when data is complete', async () => {
    context.buildContext.mockResolvedValue(ctx([record('2026-12-01', '2026-12-05')]));
    const session = await service.createSession('user-1');
    const res = await service.processMessage(
      'user-1',
      session.id,
      'My last period',
      PeriodSupportIntent.LAST_PERIOD,
    );
    expect(res.status).toBe('COMPLETED');
    expect(res.message).toContain('2026-12-01');
    expect(res.followUpQuestion).toBeNull();
  });

  it('asks a follow-up question when cycle data is insufficient', async () => {
    context.buildContext.mockResolvedValue(ctx([record('2026-12-01', '2026-12-05')]));
    const session = await service.createSession('user-1');
    const res = await service.processMessage(
      'user-1',
      session.id,
      'When is my next period?',
      PeriodSupportIntent.NEXT_PERIOD_PREDICTION,
    );
    expect(res.status).toBe('WAITING_FOR_USER_INPUT');
    expect(res.followUpQuestion?.id).toBe('usual_cycle_length');
    expect(res.followUpQuestion?.allowSkip).toBe(true);
  });

  it('predicts next period with two records', async () => {
    context.buildContext.mockResolvedValue(
      ctx([
        record('2026-10-01', '2026-10-05'),
        record('2026-10-29', '2026-11-02'),
      ]),
    );
    const session = await service.createSession('user-1');
    const res = await service.processMessage(
      'user-1',
      session.id,
      'next period',
      PeriodSupportIntent.NEXT_PERIOD_PREDICTION,
    );
    expect(res.status).toBe('COMPLETED');
    expect(res.message).toContain('2026-11-26');
  });

  it('isolates sessions between users', async () => {
    const session = await service.createSession('user-1');
    await expect(service.getSession('user-2', session.id)).rejects.toBeInstanceOf(
      NotFoundException,
    );
    await expect(service.deleteSession('user-2', session.id)).rejects.toBeInstanceOf(
      NotFoundException,
    );
  });

  it('records follow-up answers', async () => {
    const session = await service.createSession('user-1');
    const res = await service.submitAnswer(
      'user-1',
      session.id,
      'usual_cycle_length',
      '29',
    );
    expect(res.data.answerRecorded).toBe(true);
    const stored = await service.getSession('user-1', session.id);
    expect(stored.answers[0]).toEqual({
      questionId: 'usual_cycle_length',
      answer: '29',
      answerType: 'text',
    });
  });

  it('deletes a session for its owner', async () => {
    const session = await service.createSession('user-1');
    await service.deleteSession('user-1', session.id);
    await expect(service.getSession('user-1', session.id)).rejects.toBeInstanceOf(
      NotFoundException,
    );
  });
});
