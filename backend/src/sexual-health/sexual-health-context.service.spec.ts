import { GUARDS_METADATA } from '@nestjs/common/constants';
import { jest } from '@jest/globals';
import { SexualHealthContextService } from './sexual-health-context.service';
import { SexualHealthQuestioningService } from './sexual-health-questioning.service';
import { SexualHealthController } from './sexual-health.controller';
import { SupabaseAuthGuard } from '../auth/supabase-auth.guard';
import { SexualConcern } from './enums/sexual-concern.enum';
import {
  SexualHealthCheckInRecord,
  SexualHealthContext,
} from './interfaces/sexual-health.interface';
import { SexualHealthPreferencesRecord } from './interfaces/sexual-health.interface';

const makeRecord = (
  overrides: Partial<SexualHealthCheckInRecord> = {},
): SexualHealthCheckInRecord => ({
  id: '11111111-1111-4111-8111-111111111111',
  userId: 'user-1',
  date: '2026-12-23',
  activityOccurred: true,
  protectionUsed: true,
  protectionMethods: ['condom'],
  contraceptionMethods: null,
  missedDoses: null,
  protectionFailure: null,
  emergencyContraceptionUsed: null,
  pregnancyConcern: null,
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
  emotionalComfort: 7,
  emotions: ['safe'],
  anxietyLevel: null,
  feltSafe: null,
  relationshipConcerns: null,
  consentStatus: 'consensual',
  safetyConcern: null,
  safetyNotes: 'private safety detail',
  lastScreeningDate: null,
  screeningConcerns: null,
  interestedInTestingInfo: null,
  privateNotes: 'private journal content',
  createdAt: '2026-12-23T10:00:00.000Z',
  updatedAt: '2026-12-23T10:00:00.000Z',
  ...overrides,
});

const makePreferences = (
  overrides: Partial<SexualHealthPreferencesRecord> = {},
): SexualHealthPreferencesRecord => ({
  userId: 'user-1',
  pregnancyIntention: null,
  aiPersonalizationEnabled: true,
  aiContextWindowDays: 30,
  aiIncludePrivateNotes: false,
  screeningRemindersEnabled: false,
  createdAt: '2026-12-01T00:00:00.000Z',
  updatedAt: '2026-12-01T00:00:00.000Z',
  ...overrides,
});

const emptyContext = (): SexualHealthContext => ({
  personalizationEnabled: true,
  recentCheckIn: makeRecord(),
  activityOccurred: true,
  averageDesireLevel: 6,
  averageEmotionalComfort: 7,
  reportedSymptoms: [],
  recentTrackedSymptoms: [],
  painReported: false,
  averagePainSeverity: null,
  protectionFailureReported: null,
  pregnancyConcernReported: null,
  consentStatus: 'consensual',
  safetyConcernReported: null,
  cyclePhase: null,
  cyclePhaseSource: 'unavailable',
  includesPrivateNotes: false,
  dataAvailability: { checkInCount: 1, periodDays: 30, hasCycleData: false },
  observationCounts: { desire: 1, emotionalComfort: 1, symptoms: 0 },
});

describe('SexualHealthContextService', () => {
  let service: SexualHealthContextService;
  let sexualHealthService: any;
  let symptomsService: any;

  beforeEach(() => {
    sexualHealthService = {
      getPreferences: jest.fn().mockResolvedValue(makePreferences()),
      getRecentCheckIns: jest.fn().mockResolvedValue([makeRecord()]),
      getCyclePhaseForToday: jest
        .fn()
        .mockResolvedValue({ phase: 'luteal', source: 'estimated' }),
    };
    symptomsService = {
      getRecentSymptoms: jest.fn().mockResolvedValue([
        { name: 'headache', severity: 4, symptomDate: '2026-12-22' },
      ]),
    };
    service = new SexualHealthContextService(
      sexualHealthService,
      symptomsService,
    );
  });

  it('returns no health data when AI personalization is off', async () => {
    sexualHealthService.getPreferences.mockResolvedValue(
      makePreferences({ aiPersonalizationEnabled: false }),
    );
    const context = await service.getSexualHealthContext('user-1');
    expect(context.personalizationEnabled).toBe(false);
    expect(context.recentCheckIn).toBeNull();
    expect(context.averageDesireLevel).toBeNull();
    expect(context.dataAvailability.checkInCount).toBe(0);
    expect(sexualHealthService.getRecentCheckIns).not.toHaveBeenCalled();
  });

  it('returns structured context when personalization is on', async () => {
    const context = await service.getSexualHealthContext('user-1', {
      days: 14,
    });
    expect(context.personalizationEnabled).toBe(true);
    expect(context.averageDesireLevel).toBe(6);
    expect(context.cyclePhaseSource).toBe('estimated');
    expect(context.recentTrackedSymptoms).toHaveLength(1);
    expect(context.dataAvailability).toEqual({
      checkInCount: 1,
      periodDays: 14,
      hasCycleData: true,
    });
    expect(sexualHealthService.getRecentCheckIns).toHaveBeenCalledWith(
      'user-1',
      14,
    );
  });

  it('excludes private journal and safety notes from AI context by default', async () => {
    const context = await service.getSexualHealthContext('user-1');
    expect(context.recentCheckIn?.privateNotes).toBeNull();
    expect(context.recentCheckIn?.safetyNotes).toBeNull();
    expect(context.includesPrivateNotes).toBe(false);
    expect(context.recentCheckIn?.userId).toBeUndefined();
  });

  it('includes private notes only when both user permissions allow it', async () => {
    const blocked = await service.getSexualHealthContext('user-1', {
      includePrivateNotes: true,
    });
    expect(blocked.recentCheckIn?.privateNotes).toBeNull();

    sexualHealthService.getPreferences.mockResolvedValue(
      makePreferences({ aiIncludePrivateNotes: true }),
    );
    const allowed = await service.getSexualHealthContext('user-1', {
      includePrivateNotes: true,
    });
    expect(allowed.recentCheckIn?.privateNotes).toBe('private journal content');
    expect(allowed.includesPrivateNotes).toBe(true);
  });

  it('preserves missing health information as null', async () => {
    sexualHealthService.getRecentCheckIns.mockResolvedValue([
      makeRecord({
        desireLevel: null,
        emotionalComfort: null,
        painExperienced: null,
        pregnancyConcern: null,
      }),
    ]);
    const context = await service.getSexualHealthContext('user-1');
    expect(context.averageDesireLevel).toBeNull();
    expect(context.averageEmotionalComfort).toBeNull();
    expect(context.painReported).toBeNull();
    expect(context.pregnancyConcernReported).toBeNull();
  });

  it('keeps working when the symptom module has no data', async () => {
    symptomsService.getRecentSymptoms.mockRejectedValue(new Error('no table'));
    const context = await service.getSexualHealthContext('user-1');
    expect(context.recentTrackedSymptoms).toEqual([]);
    expect(context.personalizationEnabled).toBe(true);
  });

  it('uses only the user id from authentication for reads', async () => {
    await service.getSexualHealthContext('user-1');
    expect(sexualHealthService.getRecentCheckIns).toHaveBeenCalledWith(
      'user-1',
      30,
    );
    expect(sexualHealthService.getPreferences).toHaveBeenCalledWith('user-1');
  });
});

describe('SexualHealthQuestioningService', () => {
  let service: SexualHealthQuestioningService;
  let contextService: any;

  beforeEach(() => {
    contextService = {
      getSexualHealthContext: jest.fn().mockResolvedValue(emptyContext()),
    };
    service = new SexualHealthQuestioningService(contextService);
  });

  it('asks one missing question at a time', async () => {
    const question = await service.getNextQuestion(
      'user-1',
      SexualConcern.PREGNANCY_CONCERN,
    );
    expect(question.question).toBe(
      'Did any protection method fail, such as a broken condom?',
    );
    expect(question.field).toBe('protectionFailure');
    expect(question.urgent).toBe(false);
    expect(question.missingFields).toContain('pregnancyTestStatus');
  });

  it('does not repeat known information', async () => {
    const context = emptyContext();
    context.recentCheckIn = makeRecord({ protectionFailure: false });
    const question = service.selectQuestion(
      SexualConcern.PREGNANCY_CONCERN,
      context,
    );
    expect(question.knownFacts).toEqual({ protectionFailure: false });
    expect(question.field).toBe('possibleSpermExposure');
  });

  it('lets the caller skip sensitive questions', async () => {
    const context = emptyContext();
    const question = service.selectQuestion(
      SexualConcern.PREGNANCY_CONCERN,
      context,
      ['protectionFailure', 'possibleSpermExposure'],
    );
    expect(question.field).toBe('emergencyContraceptionUsed');
  });

  it('stops routine questions for urgent symptoms', async () => {
    const context = emptyContext();
    context.recentCheckIn = makeRecord({
      painExperienced: true,
      painSeverity: 9,
    });
    const question = service.selectQuestion(
      SexualConcern.PAIN_OR_DISCOMFORT,
      context,
    );
    expect(question.urgent).toBe(true);
    expect(question.stopRoutineQuestions).toBe(true);
    expect(question.question).toBeNull();
    expect(question.message).toContain('urgent medical care');
  });

  it('gives a supportive message for a non-consensual report', async () => {
    const context = emptyContext();
    context.consentStatus = 'non_consensual';
    context.recentCheckIn = makeRecord({ consentStatus: 'non_consensual' });
    const question = service.selectQuestion(
      SexualConcern.CONSENT_AND_SAFETY,
      context,
    );
    expect(question.stopRoutineQuestions).toBe(true);
    expect(question.message).toContain('You do not have to share details');
  });

  it('stops when all questions for the concern are answered', async () => {
    const context = emptyContext();
    context.recentCheckIn = makeRecord({
      lastScreeningDate: '2026-06-01',
      screeningConcerns: false,
      interestedInTestingInfo: false,
    });
    const question = service.selectQuestion(
      SexualConcern.STI_SCREENING_CONCERN,
      context,
    );
    expect(question.stopRoutineQuestions).toBe(true);
    expect(question.question).toBeNull();
  });

  it('does not ask routine questions without personalization consent', async () => {
    const context = emptyContext();
    context.personalizationEnabled = false;
    context.recentCheckIn = null;
    const question = service.selectQuestion(
      SexualConcern.PREGNANCY_CONCERN,
      context,
    );
    expect(question.field).toBe('protectionFailure');
    expect(question.sensitive).toBe(false);
  });
});

describe('SexualHealthController auth', () => {
  it('protects every route with the Supabase auth guard', () => {
    const guards = Reflect.getMetadata(
      GUARDS_METADATA,
      SexualHealthController,
    );
    expect(guards).toContain(SupabaseAuthGuard);
  });
});
