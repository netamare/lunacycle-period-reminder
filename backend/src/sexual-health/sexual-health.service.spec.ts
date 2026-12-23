import { BadRequestException, NotFoundException } from '@nestjs/common';
import { validate } from 'class-validator';
import { plainToInstance } from 'class-transformer';
import { jest } from '@jest/globals';
import { SexualHealthService } from './sexual-health.service';
import { SexualHealthRepository } from './sexual-health.repository';
import { CreateSexualHealthCheckInDto } from './dto/create-checkin.dto';
import { UpdateSexualHealthCheckInDto } from './dto/update-checkin.dto';
import { SexualHealthQueryDto } from './dto/checkin-query.dto';
import { SexualHealthCheckInRecord } from './interfaces/sexual-health.interface';

const makeRecord = (
  overrides: Partial<SexualHealthCheckInRecord> = {},
): SexualHealthCheckInRecord => ({
  id: '11111111-1111-4111-8111-111111111111',
  userId: 'user-1',
  date: '2026-12-23',
  activityOccurred: true,
  protectionUsed: true,
  protectionMethods: ['condom'],
  contraceptionMethods: ['birth_control_pill'],
  missedDoses: false,
  protectionFailure: false,
  emergencyContraceptionUsed: null,
  pregnancyConcern: false,
  possibleSpermExposure: null,
  pregnancyTestStatus: null,
  pregnancyIntention: null,
  painExperienced: false,
  painSeverity: null,
  painLocation: null,
  painTiming: null,
  painDurationMinutes: null,
  bleedingAfterActivity: null,
  recurringDiscomfort: null,
  symptoms: null,
  symptomOnsetDate: null,
  symptomSeverity: null,
  symptomDurationDays: null,
  desireLevel: 6,
  desireChange: null,
  desireConcerns: null,
  desireFactors: null,
  emotionalComfort: 8,
  emotions: ['safe'],
  anxietyLevel: 2,
  feltSafe: true,
  relationshipConcerns: null,
  consentStatus: 'consensual',
  safetyConcern: false,
  safetyNotes: null,
  lastScreeningDate: null,
  screeningConcerns: null,
  interestedInTestingInfo: null,
  privateNotes: null,
  createdAt: '2026-12-23T10:00:00.000Z',
  updatedAt: '2026-12-23T10:00:00.000Z',
  ...overrides,
});

describe('SexualHealthService', () => {
  let service: SexualHealthService;
  let repository: jest.Mocked<SexualHealthRepository>;
  let cycleService: { getCycleHistory: jest.Mock };
  let healthPatternsService: { findAll: jest.Mock };

  beforeEach(() => {
    repository = {
      create: jest.fn(),
      findById: jest.fn(),
      findByDate: jest.fn(),
      update: jest.fn(),
      delete: jest.fn(),
      findAll: jest.fn(),
      list: jest.fn(),
      findPreferences: jest.fn(),
      upsertPreferences: jest.fn(),
    } as unknown as jest.Mocked<SexualHealthRepository>;
    cycleService = { getCycleHistory: jest.fn().mockResolvedValue([]) };
    healthPatternsService = { findAll: jest.fn().mockResolvedValue([]) };
    service = new SexualHealthService(
      repository,
      cycleService as any,
      healthPatternsService as any,
    );
  });

  it('creates a minimal check-in with only a date', async () => {
    const created = makeRecord({
      activityOccurred: null,
      desireLevel: null,
      emotionalComfort: null,
    });
    repository.create.mockResolvedValue(created);
    const result = await service.create('user-1', { date: '2026-12-23' });
    expect(repository.create).toHaveBeenCalledWith('user-1', {
      date: '2026-12-23',
    });
    expect(result.activityOccurred).toBeNull();
  });

  it('creates a complete check-in', async () => {
    repository.create.mockResolvedValue(makeRecord());
    const dto: CreateSexualHealthCheckInDto = {
      date: '2026-12-23',
      activityOccurred: true,
      protectionUsed: true,
      protectionMethods: ['condom'] as any,
      contraceptionMethods: ['birth_control_pill'] as any,
      protectionFailure: false,
      pregnancyConcern: false,
      painExperienced: false,
      desireLevel: 6,
      emotionalComfort: 8,
      emotions: ['safe'] as any,
      consentStatus: 'consensual' as any,
      safetyConcern: false,
    };
    const result = await service.create('user-1', dto);
    expect(result.id).toBe(created().id);
    expect(result.contraceptionMethods).toEqual(['birth_control_pill']);
  });

  function created() {
    return makeRecord();
  }

  it('rejects a symptom onset date after the check-in date', async () => {
    await expect(
      service.create('user-1', {
        date: '2026-12-20',
        symptomOnsetDate: '2026-12-22',
      }),
    ).rejects.toBeInstanceOf(BadRequestException);
  });

  it('updates a check-in for the owner', async () => {
    repository.findById.mockResolvedValue(makeRecord());
    repository.update.mockResolvedValue(makeRecord({ desireLevel: 9 }));
    const dto: UpdateSexualHealthCheckInDto = { desireLevel: 9 };
    const result = await service.update('user-1', created().id, dto);
    expect(repository.update).toHaveBeenCalledWith('user-1', created().id, dto);
    expect(result.desireLevel).toBe(9);
  });

  it('returns 404 when another user updates a check-in', async () => {
    repository.findById.mockResolvedValue(null);
    await expect(
      service.update('user-2', created().id, { desireLevel: 4 }),
    ).rejects.toBeInstanceOf(NotFoundException);
  });

  it('deletes a check-in and scopes the query to the user', async () => {
    repository.findById.mockResolvedValue(makeRecord());
    repository.delete.mockResolvedValue(undefined);
    await service.delete('user-1', created().id);
    expect(repository.delete).toHaveBeenCalledWith('user-1', created().id);
  });

  it('returns 404 when another user deletes a check-in', async () => {
    repository.findById.mockResolvedValue(null);
    await expect(
      service.delete('user-2', created().id),
    ).rejects.toBeInstanceOf(NotFoundException);
  });

  it('gets a check-in only for the owner', async () => {
    repository.findById.mockResolvedValue(null);
    await expect(
      service.findById('user-2', created().id),
    ).rejects.toBeInstanceOf(NotFoundException);
  });

  it('lists check-ins with pagination and filters', async () => {
    repository.list.mockResolvedValue({ data: [makeRecord()], total: 21 });
    const query = plainToInstance(SexualHealthQueryDto, {
      page: '2',
      limit: '10',
      activityOccurred: 'true',
    });
    const result = await service.getCheckIns('user-1', query);
    expect(repository.list).toHaveBeenCalledWith('user-1', 2, 10, {
      activityOccurred: true,
      startDate: undefined,
      endDate: undefined,
      hasSymptoms: undefined,
      pregnancyConcern: undefined,
      consentStatus: undefined,
    });
    expect(result.pagination).toEqual({
      page: 2,
      limit: 10,
      total: 21,
      totalPages: 3,
    });
  });

  it('returns history newest first from the repository', async () => {
    const records = [
      makeRecord({ id: 'a', date: '2026-12-23' }),
      makeRecord({ id: 'b', date: '2026-12-22' }),
    ];
    repository.findAll.mockResolvedValue(records);
    const result = await service.getHistory('user-1', new SexualHealthQueryDto());
    expect(result.map((record) => record.id)).toEqual(['a', 'b']);
  });

  it('returns all of today\'s check-ins', async () => {
    repository.findByDate.mockResolvedValue([
      makeRecord({ id: 'a' }),
      makeRecord({ id: 'b' }),
    ]);
    const result = await service.getToday('user-1', 'UTC');
    expect(result.hasCheckIn).toBe(true);
    expect(result.checkIns).toHaveLength(2);
    expect(result.data?.id).toBe('a');
  });

  it('calculates a summary and ignores missing values', async () => {
    const records = [
      makeRecord({ desireLevel: 4, emotionalComfort: 6, painExperienced: true, painSeverity: 5, symptoms: ['itching'] }),
      makeRecord({ desireLevel: 8, emotionalComfort: null, painExperienced: false, painSeverity: null, symptoms: ['itching', 'burning'] }),
      makeRecord({ desireLevel: null, emotionalComfort: null, painExperienced: null, painSeverity: null, symptoms: null }),
    ];
    repository.findAll.mockResolvedValue(records);
    const summary = await service.getSummary('user-1', new SexualHealthQueryDto());
    expect(summary.totalCheckIns).toBe(3);
    expect(summary.averageDesireLevel).toBe(6);
    expect(summary.averageEmotionalComfort).toBe(6);
    expect(summary.painFrequency).toBe(0.5);
    expect(summary.commonSymptoms[0]).toEqual({ symptom: 'itching', count: 2 });
    expect(summary.observationCounts.desire).toBe(2);
    expect(summary.observationCounts.pain).toBe(2);
  });

  it('returns null averages when there is not enough data', async () => {
    repository.findAll.mockResolvedValue([]);
    const summary = await service.getSummary('user-1', new SexualHealthQueryDto());
    expect(summary.totalCheckIns).toBe(0);
    expect(summary.averageDesireLevel).toBeNull();
    expect(summary.averageEmotionalComfort).toBeNull();
    expect(summary.painFrequency).toBeNull();
  });

  it('reports unavailable cycle phases when cycle data is missing', async () => {
    repository.findAll.mockResolvedValue([makeRecord()]);
    cycleService.getCycleHistory.mockResolvedValue([]);
    const patterns = await service.getPatterns(
      'user-1',
      new SexualHealthQueryDto(),
    );
    expect(patterns.cyclePhaseSource).toBe('unavailable');
    expect(patterns.cyclePhasePatterns).toEqual([]);
    expect(patterns.notes.length).toBeGreaterThan(0);
  });

  it('returns estimated cycle phase patterns when cycle data exists', async () => {
    const records = [
      makeRecord({ date: '2026-12-01', desireLevel: 5 }),
      makeRecord({ date: '2026-12-15', desireLevel: 7 }),
    ];
    repository.findAll.mockResolvedValue(records);
    cycleService.getCycleHistory.mockResolvedValue([
      { startDate: '2026-11-25', endDate: '2026-11-30' },
      { startDate: '2026-12-23', endDate: null },
    ]);
    const patterns = await service.getPatterns(
      'user-1',
      new SexualHealthQueryDto(),
    );
    expect(patterns.cyclePhaseSource).toBe('estimated');
    expect(patterns.cyclePhasePatterns.length).toBeGreaterThan(0);
    const phases = patterns.cyclePhasePatterns.map((item) => item.phase);
    expect(phases).not.toContain('ovulation_confirmed');
  });

  it('builds associations from health patterns by date', async () => {
    repository.findAll.mockResolvedValue([
      makeRecord({ date: '2026-12-01', desireLevel: 4, emotionalComfort: 5 }),
      makeRecord({ date: '2026-12-02', desireLevel: 8, emotionalComfort: 9 }),
    ]);
    healthPatternsService.findAll.mockResolvedValue([
      { date: '2026-12-01', stressLevel: 9, fatigueLevel: 8, sleepHours: 4 },
      { date: '2026-12-02', stressLevel: 2, fatigueLevel: 2, sleepHours: 8 },
    ]);
    const patterns = await service.getPatterns(
      'user-1',
      new SexualHealthQueryDto(),
    );
    expect(patterns.associations.stress).toHaveLength(2);
    const high = patterns.associations.stress.find((item) => item.factorValue === 3);
    expect(high?.averageDesireLevel).toBe(4);
    expect(high?.observations).toBe(1);
  });

  it('returns default preferences and stores updates', async () => {
    repository.findPreferences.mockResolvedValue(null);
    const defaults = await service.getPreferences('user-1');
    expect(defaults.aiPersonalizationEnabled).toBe(false);
    expect(defaults.aiContextWindowDays).toBe(30);

    repository.upsertPreferences.mockResolvedValue({
      ...defaults,
      aiPersonalizationEnabled: true,
    });
    const updated = await service.updatePreferences('user-1', {
      aiPersonalizationEnabled: true,
    });
    expect(updated.aiPersonalizationEnabled).toBe(true);
  });

  describe('DTO validation', () => {
    it('requires a valid check-in date', async () => {
      const dto = plainToInstance(CreateSexualHealthCheckInDto, {
        date: 'not-a-date',
      });
      const errors = await validate(dto);
      expect(errors.length).toBeGreaterThan(0);
    });

    it('rejects an invalid rating value', async () => {
      const dto = plainToInstance(CreateSexualHealthCheckInDto, {
        date: '2026-12-23',
        desireLevel: 11,
      });
      const errors = await validate(dto);
      expect(errors.some((error) => error.property === 'desireLevel')).toBe(true);
    });

    it('rejects an invalid enum value', async () => {
      const dto = plainToInstance(CreateSexualHealthCheckInDto, {
        date: '2026-12-23',
        consentStatus: 'maybe',
      });
      const errors = await validate(dto);
      expect(errors.some((error) => error.property === 'consentStatus')).toBe(
        true,
      );
    });

    it('rejects duplicate array values and negative durations', async () => {
      const dto = plainToInstance(CreateSexualHealthCheckInDto, {
        date: '2026-12-23',
        symptoms: ['itching', 'itching'],
        painDurationMinutes: -1,
      });
      const errors = await validate(dto);
      const properties = errors.map((error) => error.property);
      expect(properties).toContain('symptoms');
      expect(properties).toContain('painDurationMinutes');
    });

    it('rejects a user id in the body', async () => {
      const dto = plainToInstance(CreateSexualHealthCheckInDto, {
        date: '2026-12-23',
        userId: 'user-2',
      });
      const errors = await validate(dto, {
        whitelist: true,
        forbidNonWhitelisted: true,
      });
      expect(errors.length).toBeGreaterThan(0);
    });

    it('allows an empty update body for partial updates', async () => {
      const dto = plainToInstance(UpdateSexualHealthCheckInDto, {});
      const errors = await validate(dto);
      expect(errors).toEqual([]);
    });

    it('rejects an inverted date range', async () => {
      const dto = plainToInstance(SexualHealthQueryDto, {
        startDate: '2026-12-31',
        endDate: '2026-12-01',
      });
      const errors = await validate(dto);
      expect(errors.some((error) => error.property === 'startDate')).toBe(true);
    });

    it('rejects a pagination limit above 100', async () => {
      const dto = plainToInstance(SexualHealthQueryDto, { limit: 500 });
      const errors = await validate(dto);
      expect(errors.some((error) => error.property === 'limit')).toBe(true);
    });
  });
});
