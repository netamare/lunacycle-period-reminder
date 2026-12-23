import { Injectable } from '@nestjs/common';
import { SexualHealthService } from './sexual-health.service';
import { SymptomsService } from '../symptoms/symptoms.service';
import {
  SexualHealthCheckInRecord,
  SexualHealthContext,
  SexualHealthContextOptions,
} from './interfaces/sexual-health.interface';

const MAX_WINDOW_DAYS = 365;

/**
 * Builds the sexual health context that the assistant may use.
 * Data is returned only when the user enabled AI personalization.
 * Private notes and safety notes stay out unless the user opted in.
 */
@Injectable()
export class SexualHealthContextService {
  constructor(
    private readonly service: SexualHealthService,
    private readonly symptomsService: SymptomsService,
  ) {}

  private emptyContext(periodDays: number): SexualHealthContext {
    return {
      personalizationEnabled: false,
      recentCheckIn: null,
      activityOccurred: null,
      averageDesireLevel: null,
      averageEmotionalComfort: null,
      reportedSymptoms: [],
      recentTrackedSymptoms: [],
      painReported: null,
      averagePainSeverity: null,
      protectionFailureReported: null,
      pregnancyConcernReported: null,
      consentStatus: null,
      safetyConcernReported: null,
      cyclePhase: null,
      cyclePhaseSource: 'unavailable',
      includesPrivateNotes: false,
      dataAvailability: {
        checkInCount: 0,
        periodDays,
        hasCycleData: false,
      },
      observationCounts: { desire: 0, emotionalComfort: 0, symptoms: 0 },
    };
  }

  private sanitize(
    record: SexualHealthCheckInRecord,
    includePrivateNotes: boolean,
  ): Partial<SexualHealthCheckInRecord> {
    const { userId, privateNotes, safetyNotes, ...rest } = record;
    void userId;
    const sanitized: Partial<SexualHealthCheckInRecord> = { ...rest };
    sanitized.privateNotes = includePrivateNotes ? privateNotes : null;
    sanitized.safetyNotes = includePrivateNotes ? safetyNotes : null;
    return sanitized;
  }

  private round(value: number): number {
    return Math.round(value * 100) / 100;
  }

  private average(values: (number | null)[]): number | null {
    const valid = values.filter(
      (value): value is number => typeof value === 'number',
    );
    if (valid.length === 0) return null;
    return this.round(valid.reduce((a, b) => a + b, 0) / valid.length);
  }

  async getSexualHealthContext(
    authenticatedUserId: string,
    options: SexualHealthContextOptions = {},
  ): Promise<SexualHealthContext> {
    const preferences = await this.service.getPreferences(authenticatedUserId);
    const requestedDays = options.days ?? preferences.aiContextWindowDays;
    const periodDays = Math.min(
      Math.max(Math.round(requestedDays), 1),
      Math.max(Math.min(preferences.aiContextWindowDays, MAX_WINDOW_DAYS), 1),
    );

    if (!preferences.aiPersonalizationEnabled) {
      return this.emptyContext(periodDays);
    }

    const includePrivateNotes =
      options.includePrivateNotes === true &&
      preferences.aiIncludePrivateNotes === true;

    const records = await this.service.getRecentCheckIns(
      authenticatedUserId,
      periodDays,
    );
    const latest = records[0] ?? null;

    let trackedSymptoms: { name: string; severity: number; date: string }[] =
      [];
    try {
      const symptoms = await this.symptomsService.getRecentSymptoms(
        authenticatedUserId,
        10,
      );
      trackedSymptoms = symptoms.map((symptom) => ({
        name: symptom.name,
        severity: symptom.severity,
        date: symptom.symptomDate,
      }));
    } catch {
      trackedSymptoms = [];
    }

    const cycle = await this.service.getCyclePhaseForToday(authenticatedUserId);

    const symptomNames = new Set<string>();
    for (const record of records) {
      for (const symptom of record.symptoms ?? []) symptomNames.add(symptom);
    }

    return {
      personalizationEnabled: true,
      recentCheckIn: latest ? this.sanitize(latest, includePrivateNotes) : null,
      activityOccurred: latest?.activityOccurred ?? null,
      averageDesireLevel: this.average(
        records.map((record) => record.desireLevel),
      ),
      averageEmotionalComfort: this.average(
        records.map((record) => record.emotionalComfort),
      ),
      reportedSymptoms: Array.from(symptomNames),
      recentTrackedSymptoms: trackedSymptoms,
      painReported:
        records.some((record) => record.painExperienced === true) || null,
      averagePainSeverity: this.average(
        records
          .filter((record) => record.painExperienced === true)
          .map((record) => record.painSeverity),
      ),
      protectionFailureReported:
        latest && latest.protectionFailure !== null
          ? latest.protectionFailure
          : null,
      pregnancyConcernReported:
        latest && latest.pregnancyConcern !== null
          ? latest.pregnancyConcern
          : null,
      consentStatus: latest?.consentStatus ?? null,
      safetyConcernReported:
        latest && latest.safetyConcern !== null
          ? latest.safetyConcern
          : null,
      cyclePhase: cycle.phase,
      cyclePhaseSource: cycle.source,
      includesPrivateNotes: includePrivateNotes,
      dataAvailability: {
        checkInCount: records.length,
        periodDays,
        hasCycleData: cycle.source !== 'unavailable',
      },
      observationCounts: {
        desire: records.filter((record) => record.desireLevel !== null).length,
        emotionalComfort: records.filter(
          (record) => record.emotionalComfort !== null,
        ).length,
        symptoms: records.filter(
          (record) => (record.symptoms ?? []).length > 0,
        ).length,
      },
    };
  }
}
