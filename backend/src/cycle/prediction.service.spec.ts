import { PredictionService } from './prediction.service';
import { CycleRecord } from './interfaces/cycle.interface';

describe('PredictionService', () => {
  let service: PredictionService;

  beforeEach(() => {
    service = new PredictionService();
  });

  const record = (start: string, end: string | null): CycleRecord => ({
    id: start,
    userId: 'user-1',
    startDate: start,
    endDate: end,
    flow: 'medium',
    createdAt: start,
    updatedAt: start,
  });

  it('calculates period duration inclusively', () => {
    expect(service.calculatePeriodDuration(record('2026-12-01', '2026-12-05'))).toBe(5);
  });

  it('returns null period duration for ongoing period', () => {
    expect(service.calculatePeriodDuration(record('2026-12-01', null))).toBeNull();
  });

  it('calculates average cycle length', () => {
    const records = [
      record('2026-10-01', '2026-10-05'),
      record('2026-10-29', '2026-11-02'),
      record('2026-11-26', '2026-11-30'),
    ];
    expect(service.calculateAverageCycleLength(records)).toBe(28);
  });

  it('calculates current cycle day', () => {
    const records = [record('2026-12-01', '2026-12-05')];
    const today = new Date('2026-12-03T00:00:00.000Z');
    expect(service.calculateCurrentCycleDay(records, today)).toBe(3);
  });

  it('marks predictions insufficient for one record', () => {
    const records = [record('2026-12-01', '2026-12-05')];
    const result = service.calculatePredictions(records);
    expect(result.predictionStatus).toBe('insufficient_data');
    expect(result.predictedNextPeriodStart).toBeNull();
  });

  it('generates predictions for two or more records', () => {
    const records = [
      record('2026-10-01', '2026-10-05'),
      record('2026-10-29', '2026-11-02'),
    ];
    const result = service.calculatePredictions(records);
    expect(result.predictedNextPeriodStart).toBe('2026-11-26');
    expect(result.estimatedOvulationDate).toBe('2026-11-12');
  });
});
