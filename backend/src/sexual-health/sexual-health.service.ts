import {
  BadRequestException,
  HttpException,
  HttpStatus,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { SexualHealthRepository } from './sexual-health.repository';
import { CycleService } from '../cycle/cycle.service';
import { HealthPatternsService } from '../health-patterns/health-patterns.service';
import { CreateSexualHealthCheckInDto } from './dto/create-checkin.dto';
import { UpdateSexualHealthCheckInDto } from './dto/update-checkin.dto';
import { SexualHealthQueryDto } from './dto/checkin-query.dto';
import { UpdateSexualHealthPreferencesDto } from './dto/preferences.dto';
import {
  DesireTrendPoint,
  MethodFrequency,
  SexualHealthAssociation,
  SexualHealthCheckInFilters,
  SexualHealthCheckInRecord,
  SexualHealthPatterns,
  SexualHealthPreferencesRecord,
  SexualHealthSummary,
  SymptomFrequency,
} from './interfaces/sexual-health.interface';
import { HealthPatternRecord } from '../health-patterns/interfaces/health-pattern.interface';
import { CycleRecord } from '../cycle/interfaces/cycle.interface';

@Injectable()
export class SexualHealthService {
  constructor(
    private readonly repository: SexualHealthRepository,
    private readonly cycleService: CycleService,
    private readonly healthPatternsService: HealthPatternsService,
  ) {}

  private handleDatabaseError(error: unknown): never {
    const code =
      typeof error === 'object' && error !== null && 'code' in error
        ? (error as { code?: string }).code
        : undefined;
    const message =
      typeof error === 'object' && error !== null && 'message' in error
        ? String((error as { message?: unknown }).message)
        : 'Database request failed';
    throw new HttpException(
      code ? `${message} (code: ${code})` : message,
      HttpStatus.INTERNAL_SERVER_ERROR,
    );
  }

  private toFilters(
    query?: Partial<SexualHealthQueryDto>,
  ): SexualHealthCheckInFilters {
    return {
      startDate: query?.startDate,
      endDate: query?.endDate,
      activityOccurred: query?.activityOccurred,
      hasSymptoms: query?.hasSymptoms,
      pregnancyConcern: query?.pregnancyConcern,
      consentStatus: query?.consentStatus,
    };
  }

  private round(value: number): number {
    return Math.round(value * 100) / 100;
  }

  private avg(values: (number | null | undefined)[]): number | null {
    const valid = values.filter(
      (value): value is number => typeof value === 'number',
    );
    if (valid.length === 0) return null;
    return this.round(valid.reduce((a, b) => a + b, 0) / valid.length);
  }

  private frequency(values: (string[] | null)[]): { value: string; count: number }[] {
    const counts = new Map<string, number>();
    for (const list of values) {
      const seen = new Set<string>();
      for (const value of list ?? []) {
        if (seen.has(value)) continue;
        seen.add(value);
        counts.set(value, (counts.get(value) ?? 0) + 1);
      }
    }
    return Array.from(counts.entries())
      .map(([value, count]) => ({ value, count }))
      .sort((a, b) => b.count - a.count || a.value.localeCompare(b.value));
  }

  private toSymptomFrequency(values: (string[] | null)[]): SymptomFrequency[] {
    return this.frequency(values).map(({ value, count }) => ({
      symptom: value,
      count,
    }));
  }

  private toMethodFrequency(values: (string[] | null)[]): MethodFrequency[] {
    return this.frequency(values).map(({ value, count }) => ({
      method: value,
      count,
    }));
  }

  private validateDates(dto: CreateSexualHealthCheckInDto): void {
    if (dto.symptomOnsetDate && dto.symptomOnsetDate > dto.date) {
      throw new BadRequestException(
        'symptomOnsetDate cannot be after the check-in date',
      );
    }
  }

  async create(
    userId: string,
    dto: CreateSexualHealthCheckInDto,
  ): Promise<SexualHealthCheckInRecord> {
    this.validateDates(dto);
    try {
      return await this.repository.create(userId, dto);
    } catch (error) {
      this.handleDatabaseError(error);
    }
  }

  async update(
    userId: string,
    id: string,
    dto: UpdateSexualHealthCheckInDto,
  ): Promise<SexualHealthCheckInRecord> {
    const existing = await this.repository.findById(userId, id);
    if (!existing) {
      throw new NotFoundException('Sexual health check-in not found');
    }
    const date = dto.date ?? existing.date;
    const onset = dto.symptomOnsetDate ?? existing.symptomOnsetDate;
    if (onset && onset > date) {
      throw new BadRequestException(
        'symptomOnsetDate cannot be after the check-in date',
      );
    }
    try {
      return await this.repository.update(userId, id, dto);
    } catch (error) {
      this.handleDatabaseError(error);
    }
  }

  async delete(userId: string, id: string): Promise<void> {
    const existing = await this.repository.findById(userId, id);
    if (!existing) {
      throw new NotFoundException('Sexual health check-in not found');
    }
    await this.repository.delete(userId, id);
  }

  async findById(
    userId: string,
    id: string,
  ): Promise<SexualHealthCheckInRecord> {
    const record = await this.repository.findById(userId, id);
    if (!record) {
      throw new NotFoundException('Sexual health check-in not found');
    }
    return record;
  }

  async getCheckIns(userId: string, query: SexualHealthQueryDto) {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const result = await this.repository.list(
      userId,
      page,
      limit,
      this.toFilters(query),
    );
    const totalPages = Math.ceil(result.total / limit) || 0;
    return {
      data: result.data,
      pagination: { page, limit, total: result.total, totalPages },
    };
  }

  async getHistory(
    userId: string,
    query: SexualHealthQueryDto,
  ): Promise<SexualHealthCheckInRecord[]> {
    return this.repository.findAll(userId, this.toFilters(query));
  }

  async getToday(
    userId: string,
    timezone?: string,
  ): Promise<{
    hasCheckIn: boolean;
    data: SexualHealthCheckInRecord | null;
    checkIns: SexualHealthCheckInRecord[];
  }> {
    const date = this.todayDateString(timezone);
    const checkIns = await this.repository.findByDate(userId, date);
    return {
      hasCheckIn: checkIns.length > 0,
      data: checkIns[0] ?? null,
      checkIns,
    };
  }

  async getSummary(
    userId: string,
    query: SexualHealthQueryDto,
  ): Promise<SexualHealthSummary> {
    const records = await this.repository.findAll(
      userId,
      this.toFilters(query),
    );
    const painObservations = records.filter(
      (record) => record.painExperienced !== null,
    );
    const painCount = painObservations.filter(
      (record) => record.painExperienced === true,
    ).length;
    const desireValues = records.map((record) => record.desireLevel);
    const comfortValues = records.map((record) => record.emotionalComfort);
    const anxietyValues = records.map((record) => record.anxietyLevel);
    const painSeverityValues = records
      .filter((record) => record.painExperienced === true)
      .map((record) => record.painSeverity);

    return {
      totalCheckIns: records.length,
      totalActivityCheckIns: records.filter(
        (record) => record.activityOccurred === true,
      ).length,
      averageDesireLevel: this.avg(desireValues),
      averageEmotionalComfort: this.avg(comfortValues),
      averagePainSeverity: this.avg(painSeverityValues),
      painFrequency:
        painObservations.length > 0
          ? this.round(painCount / painObservations.length)
          : null,
      commonSymptoms: this.toSymptomFrequency(
        records.map((record) => record.symptoms),
      ),
      protectionMethodFrequency: this.toMethodFrequency(
        records.map((record) => record.protectionMethods),
      ),
      contraceptionMethodFrequency: this.toMethodFrequency(
        records.map((record) => record.contraceptionMethods),
      ),
      emotionalPatterns: {
        emotionFrequency: this.frequency(
          records.map((record) => record.emotions),
        ).map(({ value, count }) => ({ emotion: value, count })),
        averageComfort: this.avg(comfortValues),
        averageAnxiety: this.avg(anxietyValues),
        safetyConcernCount: records.filter(
          (record) => record.safetyConcern === true,
        ).length,
      },
      observationCounts: {
        desire: desireValues.filter((value) => value !== null).length,
        emotionalComfort: comfortValues.filter((value) => value !== null)
          .length,
        pain: painObservations.length,
        symptoms: records.filter((record) => (record.symptoms ?? []).length > 0)
          .length,
        activity: records.filter(
          (record) => record.activityOccurred !== null,
        ).length,
        contraception: records.filter(
          (record) => (record.contraceptionMethods ?? []).length > 0,
        ).length,
      },
    };
  }

  async getPatterns(
    userId: string,
    query: SexualHealthQueryDto,
  ): Promise<SexualHealthPatterns> {
    const records = await this.repository.findAll(
      userId,
      this.toFilters(query),
    );
    const desireValues = records.map((record) => record.desireLevel);
    const comfortValues = records.map((record) => record.emotionalComfort);
    const discomfortObservations = records.filter(
      (record) =>
        record.painExperienced !== null ||
        (record.symptoms ?? []).length > 0,
    );
    const discomfortCount = discomfortObservations.filter(
      (record) =>
        record.painExperienced === true || (record.symptoms ?? []).length > 0,
    ).length;

    const cycle = await this.loadCycle(userId, records);
    const healthPatterns = await this.loadHealthPatterns(userId, records);

    return {
      totalCheckIns: records.length,
      averageDesireLevel: this.avg(desireValues),
      averageEmotionalComfort: this.avg(comfortValues),
      discomfortFrequency:
        discomfortObservations.length > 0
          ? this.round(discomfortCount / discomfortObservations.length)
          : null,
      commonSymptoms: this.toSymptomFrequency(
        records.map((record) => record.symptoms),
      ),
      desireTrends: this.buildDesireTrends(records),
      cyclePhasePatterns: cycle.data,
      cyclePhaseSource: cycle.source,
      associations: {
        stress: this.buildAssociations(records, healthPatterns, 'stress'),
        fatigue: this.buildAssociations(records, healthPatterns, 'fatigue'),
        sleep: this.buildAssociations(records, healthPatterns, 'sleep'),
      },
      observationCounts: {
        desire: desireValues.filter((value) => value !== null).length,
        emotionalComfort: comfortValues.filter((value) => value !== null)
          .length,
        cyclePhased: cycle.phasedCount,
      },
      notes: [
        'These are observations from your own records, not medical findings.',
        'Estimated cycle phases use predicted dates and are not confirmed ovulation.',
      ],
    };
  }

  private buildDesireTrends(
    records: SexualHealthCheckInRecord[],
  ): DesireTrendPoint[] {
    const groups = new Map<string, SexualHealthCheckInRecord[]>();
    for (const record of records) {
      const key = record.date.slice(0, 7);
      const list = groups.get(key) ?? [];
      list.push(record);
      groups.set(key, list);
    }
    return Array.from(groups.entries())
      .sort(([a], [b]) => (a < b ? -1 : 1))
      .map(([period, list]) => ({
        period,
        checkIns: list.length,
        averageDesireLevel: this.avg(list.map((r) => r.desireLevel)),
        averageEmotionalComfort: this.avg(list.map((r) => r.emotionalComfort)),
      }));
  }

  private async loadCycle(
    userId: string,
    records: SexualHealthCheckInRecord[],
  ): Promise<{
    data: SexualHealthPatterns['cyclePhasePatterns'];
    source: 'estimated' | 'unavailable';
    phasedCount: number;
  }> {
    let cycles: CycleRecord[] = [];
    try {
      cycles = await this.cycleService.getCycleHistory(userId);
    } catch {
      cycles = [];
    }
    return this.buildCyclePatterns(records, cycles);
  }

  private buildCyclePatterns(
    records: SexualHealthCheckInRecord[],
    cycles: CycleRecord[],
  ): {
    data: SexualHealthPatterns['cyclePhasePatterns'];
    source: 'estimated' | 'unavailable';
    phasedCount: number;
  } {
    if (!cycles || cycles.length === 0) {
      return { data: [], source: 'unavailable', phasedCount: 0 };
    }
    const averageCycleLength = this.averageCycleLength(cycles);
    const phaseMap = new Map<string, SexualHealthCheckInRecord[]>();
    for (const record of records) {
      const phase = this.phaseForDate(
        record.date,
        cycles,
        averageCycleLength,
      );
      if (!phase) continue;
      const list = phaseMap.get(phase) ?? [];
      list.push(record);
      phaseMap.set(phase, list);
    }
    const order = ['menstrual', 'follicular', 'ovulatory', 'luteal'];
    const data: SexualHealthPatterns['cyclePhasePatterns'] = [];
    let phasedCount = 0;
    for (const phase of order) {
      const list = phaseMap.get(phase);
      if (!list || list.length === 0) continue;
      phasedCount += list.length;
      data.push({
        phase,
        checkIns: list.length,
        averageDesireLevel: this.avg(list.map((r) => r.desireLevel)),
        averageEmotionalComfort: this.avg(list.map((r) => r.emotionalComfort)),
        mostFrequentSymptoms: this.toSymptomFrequency(
          list.map((r) => r.symptoms),
        ),
      });
    }
    return { data, source: 'estimated', phasedCount };
  }

  private averageCycleLength(cycles: CycleRecord[]): number | null {
    const sorted = [...cycles].sort((a, b) =>
      a.startDate < b.startDate ? -1 : 1,
    );
    const lengths: number[] = [];
    for (let index = 1; index < sorted.length; index += 1) {
      const delta =
        new Date(sorted[index].startDate + 'T00:00:00Z').getTime() -
        new Date(sorted[index - 1].startDate + 'T00:00:00Z').getTime();
      lengths.push(Math.round(delta / 86400000));
    }
    if (lengths.length === 0) return null;
    return lengths.reduce((a, b) => a + b, 0) / lengths.length;
  }

  private phaseForDate(
    date: string,
    cycles: CycleRecord[],
    averageCycleLength: number | null,
  ): string | null {
    const sorted = [...cycles].sort((a, b) =>
      a.startDate < b.startDate ? 1 : -1,
    );
    const latest = sorted.find((cycle) => cycle.startDate <= date);
    if (!latest) return null;
    const periodEnd =
      latest.endDate ??
      new Date(
        new Date(latest.startDate + 'T00:00:00Z').getTime() + 4 * 86400000,
      )
        .toISOString()
        .slice(0, 10);
    if (date >= latest.startDate && date <= periodEnd) return 'menstrual';
    if (averageCycleLength === null) return null;
    const delta =
      new Date(date + 'T00:00:00Z').getTime() -
      new Date(latest.startDate + 'T00:00:00Z').getTime();
    const cycleDay = Math.round(delta / 86400000) + 1;
    if (cycleDay < 1) return null;
    const ovulationDay = Math.round(averageCycleLength) - 14;
    if (cycleDay >= ovulationDay - 2 && cycleDay <= ovulationDay + 2) {
      return 'ovulatory';
    }
    if (cycleDay <= ovulationDay) return 'follicular';
    return 'luteal';
  }

  private async loadHealthPatterns(
    userId: string,
    records: SexualHealthCheckInRecord[],
  ): Promise<HealthPatternRecord[]> {
    if (records.length === 0) return [];
    const dates = records.map((record) => record.date).sort();
    try {
      return await this.healthPatternsService.findAll(userId, {
        startDate: dates[0],
        endDate: dates[dates.length - 1],
      });
    } catch {
      return [];
    }
  }

  private buildAssociations(
    records: SexualHealthCheckInRecord[],
    healthPatterns: HealthPatternRecord[],
    factor: 'stress' | 'fatigue' | 'sleep',
  ): SexualHealthAssociation[] {
    const healthByDate = new Map(
      healthPatterns.map((pattern) => [pattern.date, pattern]),
    );
    const buckets = new Map<string, SexualHealthCheckInRecord[]>();
    for (const record of records) {
      const pattern = healthByDate.get(record.date);
      if (!pattern) continue;
      const bucket = this.factorBucket(factor, pattern);
      if (!bucket) continue;
      const list = buckets.get(bucket) ?? [];
      list.push(record);
      buckets.set(bucket, list);
    }
    return Array.from(buckets.entries())
      .sort(([a], [b]) => a.localeCompare(b))
      .map(([bucket, list]) => ({
        factor,
        factorValue: this.bucketValue(factor, bucket),
        averageDesireLevel: this.avg(list.map((r) => r.desireLevel)),
        averageEmotionalComfort: this.avg(
          list.map((r) => r.emotionalComfort),
        ),
        observations: list.length,
      }));
  }

  private factorBucket(
    factor: 'stress' | 'fatigue' | 'sleep',
    pattern: HealthPatternRecord,
  ): string | null {
    if (factor === 'sleep') {
      if (pattern.sleepHours === null) return null;
      if (pattern.sleepHours < 6) return 'short';
      if (pattern.sleepHours <= 8) return 'typical';
      return 'long';
    }
    const value = factor === 'stress' ? pattern.stressLevel : pattern.fatigueLevel;
    if (value === null) return null;
    if (value <= 3) return 'low';
    if (value <= 6) return 'medium';
    return 'high';
  }

  private bucketValue(
    factor: 'stress' | 'fatigue' | 'sleep',
    bucket: string,
  ): number {
    const map: Record<string, number> = {
      low: 1,
      medium: 2,
      high: 3,
      short: 1,
      typical: 2,
      long: 3,
    };
    if (factor === 'sleep') return map[bucket] ?? 2;
    return map[bucket] ?? 2;
  }

  async getPreferences(
    userId: string,
  ): Promise<SexualHealthPreferencesRecord> {
    const existing = await this.repository.findPreferences(userId);
    if (existing) return existing;
    const now = new Date().toISOString();
    return {
      userId,
      pregnancyIntention: null,
      aiPersonalizationEnabled: false,
      aiContextWindowDays: 30,
      aiIncludePrivateNotes: false,
      screeningRemindersEnabled: false,
      createdAt: now,
      updatedAt: now,
    };
  }

  async updatePreferences(
    userId: string,
    dto: UpdateSexualHealthPreferencesDto,
  ): Promise<SexualHealthPreferencesRecord> {
    try {
      return await this.repository.upsertPreferences(userId, dto);
    } catch (error) {
      this.handleDatabaseError(error);
    }
  }

  async getRecentCheckIns(
    userId: string,
    days = 30,
  ): Promise<SexualHealthCheckInRecord[]> {
    const end = new Date();
    const start = new Date();
    start.setDate(start.getDate() - days);
    return this.repository.findAll(userId, {
      startDate: start.toISOString().slice(0, 10),
      endDate: end.toISOString().slice(0, 10),
    });
  }

  async getCyclePhaseForToday(
    userId: string,
    date = new Date().toISOString().slice(0, 10),
  ): Promise<{ phase: string | null; source: 'estimated' | 'unavailable' }> {
    try {
      const cycles = await this.cycleService.getCycleHistory(userId);
      const phase = this.phaseForDate(
        date,
        cycles,
        this.averageCycleLength(cycles),
      );
      return {
        phase,
        source: cycles.length === 0 ? 'unavailable' : 'estimated',
      };
    } catch {
      return { phase: null, source: 'unavailable' };
    }
  }

  private todayDateString(timezone?: string): string {
    if (timezone) {
      try {
        const formatter = new Intl.DateTimeFormat('en-CA', {
          timeZone: timezone,
          year: 'numeric',
          month: '2-digit',
          day: '2-digit',
        });
        return formatter.format(new Date());
      } catch {
        // fall through to UTC
      }
    }
    return new Date().toISOString().slice(0, 10);
  }
}
