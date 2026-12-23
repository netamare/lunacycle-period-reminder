import { ConflictException, NotFoundException } from '@nestjs/common';
import { validate } from 'class-validator';
import { HealthPatternsService } from './health-patterns.service';
import { HealthPatternsRepository } from './health-patterns.repository';
import { CreateHealthPatternDto } from './dto/create-health-pattern.dto';
import { UpdateHealthPatternDto } from './dto/update-health-pattern.dto';
import { HealthPatternQueryDto } from './dto/health-pattern-query.dto';
import { HealthPatternRecord } from './interfaces/health-pattern.interface';
import { jest } from '@jest/globals';

describe('HealthPatternsService', () => {
  let service: HealthPatternsService;
  let repository: jest.Mocked<HealthPatternsRepository>;
  let cycleService: any;

  const record = (overrides: Partial<HealthPatternRecord> = {}): HealthPatternRecord => ({
    id: '1',
    userId: 'user-1',
    date: '2026-12-23',
    primaryMood: 'anxious',
    emotions: ['anxious'],
    moodIntensity: 8,
    wellbeingScore: 4,
    stressLevel: 7,
    anxietyLevel: 6,
    sleepHours: 5.5,
    sleepQuality: 4,
    energyLevel: 3,
    fatigueLevel: 8,
    stressTriggers: ['academic_pressure'],
    focusLevel: 4,
    motivationLevel: 3,
    waterIntakeLiters: 1.5,
    activityType: 'walking',
    activityMinutes: 30,
    journal: null,
    createdAt: '2026-12-23T00:00:00.000Z',
    updatedAt: '2026-12-23T00:00:00.000Z',
    ...overrides,
  });

  beforeEach(() => {
    repository = {
      create: jest.fn(),
      findById: jest.fn(),
      findByDate: jest.fn(),
      update: jest.fn(),
      delete: jest.fn(),
      findAll: jest.fn(),
      list: jest.fn(),
    } as unknown as jest.Mocked<HealthPatternsRepository>;
    cycleService = { getCycleHistory: jest.fn().mockResolvedValue([]) };
    service = new HealthPatternsService(repository, cycleService);
  });

  it('creates a check-in', async () => {
    const dto: CreateHealthPatternDto = { date: '2026-12-23', primaryMood: 'anxious' as any };
    const created = record();
    repository.findByDate.mockResolvedValue(null);
    repository.create.mockResolvedValue(created);
    const result = await service.create('user-1', dto);
    expect(result.id).toBe('1');
  });

  it('rejects duplicate date', async () => {
    const dto: CreateHealthPatternDto = { date: '2026-12-23', primaryMood: 'happy' as any };
    repository.findByDate.mockResolvedValue(record());
    await expect(service.create('user-1', dto)).rejects.toBeInstanceOf(ConflictException);
  });

  it('rejects missing date via DTO', async () => {
    const dto = new CreateHealthPatternDto();
    const errors = await validate(dto);
    expect(errors.length).toBeGreaterThan(0);
  });

  it('rejects empty check-in via DTO', async () => {
    const dto = new CreateHealthPatternDto();
    dto.date = '2026-12-23';
    const errors = await validate(dto);
    expect(errors.length).toBeGreaterThan(0);
  });

  it('rejects invalid mood via DTO', async () => {
    const dto = new CreateHealthPatternDto();
    dto.date = '2026-12-23';
    (dto as any).primaryMood = 'notamood';
    const errors = await validate(dto);
    expect(errors.length).toBeGreaterThan(0);
  });

  it('rejects invalid rating via DTO', async () => {
    const dto = new CreateHealthPatternDto();
    dto.date = '2026-12-23';
    dto.stressLevel = 11;
    const errors = await validate(dto);
    expect(errors.length).toBeGreaterThan(0);
  });

  it('rejects sleep hours above 24 via DTO', async () => {
    const dto = new CreateHealthPatternDto();
    dto.date = '2026-12-23';
    dto.sleepHours = 25;
    const errors = await validate(dto);
    expect(errors.length).toBeGreaterThan(0);
  });

  it('rejects negative sleep hours via DTO', async () => {
    const dto = new CreateHealthPatternDto();
    dto.date = '2026-12-23';
    dto.sleepHours = -1;
    const errors = await validate(dto);
    expect(errors.length).toBeGreaterThan(0);
  });

  it('updates an existing check-in', async () => {
    const existing = record();
    const updated = record({ stressLevel: 5 });
    repository.findById.mockResolvedValue(existing);
    repository.findByDate.mockResolvedValue(null);
    repository.update.mockResolvedValue(updated);
    const dto: UpdateHealthPatternDto = { stressLevel: 5 };
    const result = await service.update('user-1', '1', dto);
    expect(result.stressLevel).toBe(5);
  });

  it('preserves omitted fields during PATCH (service passes dto)', async () => {
    const existing = record();
    repository.findById.mockResolvedValue(existing);
    repository.update.mockResolvedValue(existing);
    const dto: UpdateHealthPatternDto = { sleepHours: 7 };
    await service.update('user-1', '1', dto);
    expect(repository.update).toHaveBeenCalledWith('user-1', '1', dto);
  });

  it('throws when updating missing', async () => {
    repository.findById.mockResolvedValue(null);
    await expect(service.update('user-1', 'missing', { stressLevel: 5 })).rejects.toBeInstanceOf(NotFoundException);
  });

  it('deletes an existing check-in', async () => {
    repository.findById.mockResolvedValue(record());
    repository.delete.mockResolvedValue(undefined);
    await service.delete('user-1', '1');
    expect(repository.delete).toHaveBeenCalledWith('user-1', '1');
  });

  it('throws when deleting missing', async () => {
    repository.findById.mockResolvedValue(null);
    await expect(service.delete('user-2', '1')).rejects.toBeInstanceOf(NotFoundException);
  });

  it('returns paginated and filtered', async () => {
    const records = [record(), record({ id: '2' })];
    repository.list.mockResolvedValue({ data: records, total: 2 });
    const query = new HealthPatternQueryDto();
    query.page = 1;
    query.limit = 10;
    const result = await service.getHealthPatterns('user-1', query);
    expect(result.data.length).toBe(2);
    expect(result.total).toBe(2);
    expect(result.pagination.total).toBe(2);
  });

  it('returns today check-in', async () => {
    repository.findByDate.mockResolvedValue(record());
    const res = await service.getToday('user-1');
    expect(res.hasCheckIn).toBe(true);
    expect(res.data?.id).toBe('1');
  });

  it('handles no check-in today', async () => {
    repository.findByDate.mockResolvedValue(null);
    const res = await service.getToday('user-1');
    expect(res.hasCheckIn).toBe(false);
    expect(res.data).toBeNull();
  });

  it('filters by date range in history', async () => {
    repository.findAll.mockResolvedValue([record()]);
    const query = new HealthPatternQueryDto();
    query.startDate = '2026-12-01';
    query.endDate = '2026-12-31';
    const res = await service.getHistory('user-1', query);
    expect(res.length).toBe(1);
  });

  it('filters by mood', async () => {
    repository.findAll.mockResolvedValue([record()]);
    const query = new HealthPatternQueryDto();
    query.primaryMood = 'anxious' as any;
    const res = await service.getHistory('user-1', query);
    expect(res.length).toBe(1);
  });

  it('calculates summary', async () => {
    const records = [record(), record({ id: '2', stressLevel: 5, sleepHours: 8 })];
    repository.findAll.mockResolvedValue(records);
    const query = new HealthPatternQueryDto();
    const summary = await service.getSummary('user-1', query);
    expect(summary.totalCheckIns).toBe(2);
    expect(summary.averageStress).toBe(6);
    expect(summary.mostFrequentMood).toBe('anxious');
  });

  it('ignores missing values in averages', async () => {
    const records = [record({ stressLevel: null }), record({ id: '2', stressLevel: 5 })];
    repository.findAll.mockResolvedValue(records);
    const query = new HealthPatternQueryDto();
    const summary = await service.getSummary('user-1', query);
    expect(summary.averageStress).toBe(5);
  });

  it('handles empty summary', async () => {
    repository.findAll.mockResolvedValue([]);
    const query = new HealthPatternQueryDto();
    const summary = await service.getSummary('user-1', query);
    expect(summary.totalCheckIns).toBe(0);
    expect(summary.averageStress).toBeNull();
    expect(summary.mostFrequentMood).toBeNull();
    expect(summary.emotionFrequency).toEqual([]);
    expect(summary.triggerFrequency).toEqual([]);
  });

  it('handles missing cycle data', async () => {
    repository.findAll.mockResolvedValue([record()]);
    cycleService.getCycleHistory.mockResolvedValue([]);
    const query = new HealthPatternQueryDto();
    const res = await service.getCyclePatterns('user-1', query);
    expect(res.phaseSource).toBe('unavailable');
    expect(res.insufficientData).toBe(true);
  });
});