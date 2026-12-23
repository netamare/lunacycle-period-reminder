import {
  BadRequestException,
  ConflictException,
  HttpException,
  HttpStatus,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { HealthPatternsRepository } from './health-patterns.repository';
import { CycleService } from '../cycle/cycle.service';
import { CreateHealthPatternDto } from './dto/create-health-pattern.dto';
import { UpdateHealthPatternDto } from './dto/update-health-pattern.dto';
import { HealthPatternQueryDto } from './dto/health-pattern-query.dto';
import { HealthPatternTrendsDto, TrendPeriod } from './dto/health-pattern-trends.dto';
import {
  HealthPatternRecord,
  HealthPatternFilters,
  HealthPatternSummary,
  HealthPatternTrends,
  HealthPatternTrendPoint,
  CyclePatternsResult,
  CyclePhasePattern,
  HealthContextOptions,
  ChatbotHealthContext,
} from './interfaces/health-pattern.interface';

@Injectable()
export class HealthPatternsService {
  constructor(
    private readonly repository: HealthPatternsRepository,
    private readonly cycleService: CycleService,
  ) {}

  private handleDatabaseError(error: unknown): never {
    const code =
      typeof error === 'object' && error !== null && 'code' in error
        ? (error as { code?: string }).code
        : undefined;
    if (code === '23505') {
      throw new ConflictException('A health check-in already exists for this date');
    }
    const message =
      typeof error === 'object' && error !== null && 'message' in error
        ? String((error as { message?: unknown }).message)
        : 'Database request failed';
    throw new HttpException(
      code ? `${message} (code: ${code})` : message,
      HttpStatus.INTERNAL_SERVER_ERROR,
    );
  }

  private toFilters(query?: Partial<HealthPatternQueryDto>): HealthPatternFilters {
    return {
      primaryMood: query?.primaryMood,
      startDate: query?.startDate,
      endDate: query?.endDate,
    };
  }

  private round(value: number): number {
    return Math.round(value * 100) / 100;
  }

  private avg(values: (number | null)[]): number | null {
    const valid = values.filter((v): v is number => v !== null && v !== undefined);
    if (valid.length === 0) return null;
    return this.round(valid.reduce((a, b) => a + b, 0) / valid.length);
  }

  async create(
    userId: string,
    dto: CreateHealthPatternDto,
  ): Promise<HealthPatternRecord> {
    const existing = await this.repository.findByDate(userId, dto.date);
    if (existing) {
      throw new ConflictException('A health check-in already exists for this date');
    }
    try {
      return await this.repository.create(userId, dto);
    } catch (error) {
      this.handleDatabaseError(error);
    }
  }

  async update(
    userId: string,
    id: string,
    dto: UpdateHealthPatternDto,
  ): Promise<HealthPatternRecord> {
    const existing = await this.repository.findById(userId, id);
    if (!existing) {
      throw new NotFoundException('Health check-in not found');
    }
    if (dto.date && dto.date !== existing.date) {
      const duplicate = await this.repository.findByDate(userId, dto.date);
      if (duplicate && duplicate.id !== id) {
        throw new ConflictException('A health check-in already exists for this date');
      }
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
      throw new NotFoundException('Health check-in not found');
    }
    await this.repository.delete(userId, id);
  }

  async getHealthPatterns(userId: string, query: HealthPatternQueryDto) {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const filters = this.toFilters(query);
    const result = await this.repository.list(userId, page, limit, filters);
    const totalPages = Math.ceil(result.total / limit) || 0;
    return {
      data: result.data,
      total: result.total,
      page,
      limit,
      pagination: { page, limit, total: result.total, totalPages },
    };
  }

  async findAll(
    userId: string,
    filters?: HealthPatternFilters,
  ): Promise<HealthPatternRecord[]> {
    return this.repository.findAll(userId, filters);
  }

  // aliases
  async list(userId: string, page: number, limit: number, filters?: HealthPatternFilters) {
    return this.repository.list(userId, page, limit, filters);
  }

  async findById(
    userId: string,
    id: string,
  ): Promise<HealthPatternRecord | null> {
    return this.repository.findById(userId, id);
  }

  async getById(userId: string, id: string): Promise<HealthPatternRecord | null> {
    return this.findById(userId, id);
  }

  async getToday(
    userId: string,
    timezone?: string,
  ): Promise<{ hasCheckIn: boolean; data: HealthPatternRecord | null }> {
    const date = this.todayDateString(timezone);
    const record = await this.repository.findByDate(userId, date);
    return { hasCheckIn: !!record, data: record };
  }

  async getTodayCheckIn(userId: string, timezone?: string) {
    return this.getToday(userId, timezone);
  }

  async getHistory(userId: string, query: HealthPatternQueryDto) {
    const filters = this.toFilters(query);
    const records = await this.repository.findAll(userId, filters);
    return records;
  }

  async getSummary(
    userId: string,
    query: HealthPatternQueryDto,
  ): Promise<HealthPatternSummary> {
    const filters = this.toFilters(query);
    const records = await this.repository.findAll(userId, filters);

    const stressValues = records.map((r) => r.stressLevel);
    const anxietyValues = records.map((r) => r.anxietyLevel);
    const wellbeingValues = records.map((r) => r.wellbeingScore);
    const sleepValues = records.map((r) => r.sleepHours);
    const sleepQualityValues = records.map((r) => r.sleepQuality);
    const energyValues = records.map((r) => r.energyLevel);
    const fatigueValues = records.map((r) => r.fatigueLevel);

    // mood frequency
    const moodCounts: Record<string, number> = {};
    for (const r of records) {
      if (r.primaryMood) {
        moodCounts[r.primaryMood] = (moodCounts[r.primaryMood] ?? 0) + 1;
      }
    }
    let mostFrequentMood: string | null = null;
    let maxMood = 0;
    for (const [mood, count] of Object.entries(moodCounts)) {
      if (count > maxMood) {
        maxMood = count;
        mostFrequentMood = mood;
      }
    }

    // emotion frequency (once per check-in)
    const emotionCounts: Record<string, number> = {};
    for (const r of records) {
      const seen = new Set<string>();
      for (const e of r.emotions ?? []) {
        if (seen.has(e)) continue;
        seen.add(e);
        emotionCounts[e] = (emotionCounts[e] ?? 0) + 1;
      }
    }
    const emotionFrequency = Object.entries(emotionCounts)
      .map(([emotion, count]) => ({ emotion, count }))
      .sort((a, b) => b.count - a.count);

    // trigger frequency
    const triggerCounts: Record<string, number> = {};
    for (const r of records) {
      const seen = new Set<string>();
      for (const t of r.stressTriggers ?? []) {
        if (seen.has(t)) continue;
        seen.add(t);
        triggerCounts[t] = (triggerCounts[t] ?? 0) + 1;
      }
    }
    const triggerFrequency = Object.entries(triggerCounts)
      .map(([trigger, count]) => ({ trigger, count }))
      .sort((a, b) => b.count - a.count);

    return {
      totalCheckIns: records.length,
      averageStress: this.avg(stressValues),
      averageAnxiety: this.avg(anxietyValues),
      averageWellbeing: this.avg(wellbeingValues),
      averageSleepHours: this.avg(sleepValues),
      averageSleepQuality: this.avg(sleepQualityValues),
      averageEnergy: this.avg(energyValues),
      averageFatigue: this.avg(fatigueValues),
      mostFrequentMood,
      emotionFrequency,
      triggerFrequency,
      observationCounts: {
        stress: stressValues.filter((v) => v !== null).length,
        anxiety: anxietyValues.filter((v) => v !== null).length,
        wellbeing: wellbeingValues.filter((v) => v !== null).length,
        sleepHours: sleepValues.filter((v) => v !== null).length,
        sleepQuality: sleepQualityValues.filter((v) => v !== null).length,
        energy: energyValues.filter((v) => v !== null).length,
        fatigue: fatigueValues.filter((v) => v !== null).length,
      },
    };
  }

  async getTrends(
    userId: string,
    query: HealthPatternTrendsDto,
  ): Promise<HealthPatternTrends> {
    const period = query.period ?? TrendPeriod.WEEKLY;
    const filters: HealthPatternFilters = {
      startDate: query.startDate,
      endDate: query.endDate,
    };
    const records = await this.repository.findAll(userId, filters);

    const groups = new Map<string, HealthPatternRecord[]>();
    for (const r of records) {
      const key = this.periodKey(r.date, period);
      const list = groups.get(key) ?? [];
      list.push(r);
      groups.set(key, list);
    }

    const data: HealthPatternTrendPoint[] = Array.from(groups.entries())
      .sort(([a], [b]) => (a < b ? -1 : 1))
      .map(([key, recs]) => ({
        period: key,
        checkIns: recs.length,
        averageStress: this.avg(recs.map((r) => r.stressLevel)),
        averageSleepHours: this.avg(recs.map((r) => r.sleepHours)),
        averageEnergy: this.avg(recs.map((r) => r.energyLevel)),
        averageAnxiety: this.avg(recs.map((r) => r.anxietyLevel)),
        averageFatigue: this.avg(recs.map((r) => r.fatigueLevel)),
        averageWellbeing: this.avg(recs.map((r) => r.wellbeingScore)),
      }));

    // rename key field to match spec: weekly uses 'week', monthly 'month'? Spec example uses 'week'. 
    // We keep 'period' as the label key name in point? Spec point has 'week'. Hmm.
    // To satisfy both, include both 'period' and 'week'/'month'/'day' alias.
    const normalized = data.map((p) => {
      const point: any = { ...p };
      if (period === TrendPeriod.WEEKLY) point.week = p.period;
      if (period === TrendPeriod.MONTHLY) point.month = p.period;
      if (period === TrendPeriod.DAILY) point.day = p.period;
      point.date = p.period;
      return point;
    });

    return { period, data: normalized as HealthPatternTrendPoint[] };
  }

  private periodKey(date: string, period: TrendPeriod): string {
    if (period === TrendPeriod.DAILY) return date;
    if (period === TrendPeriod.MONTHLY) return date.slice(0, 7);
    // weekly ISO
    const d = new Date(date + 'T00:00:00Z');
    const target = new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate()));
    const dayNum = target.getUTCDay() || 7;
    target.setUTCDate(target.getUTCDate() + 4 - dayNum);
    const yearStart = new Date(Date.UTC(target.getUTCFullYear(), 0, 1));
    const weekNo = Math.ceil((((target.getTime() - yearStart.getTime()) / 86400000) + 1) / 7);
    const year = target.getUTCFullYear();
    return `${year}-W${String(weekNo).padStart(2, '0')}`;
  }

  async getCyclePatterns(
    userId: string,
    query: HealthPatternQueryDto,
  ): Promise<CyclePatternsResult> {
    const filters = this.toFilters(query);
    const records = await this.repository.findAll(userId, filters);

    let cycles: any[] = [];
    try {
      cycles = await this.cycleService.getCycleHistory(userId);
    } catch {
      cycles = [];
    }

    if (!cycles || cycles.length === 0) {
      return { data: [], phaseSource: 'unavailable', insufficientData: true };
    }

    const avgCycleLength = this.computeAvgCycleLength(cycles);

    const phaseMap = new Map<string, HealthPatternRecord[]>();
    for (const r of records) {
      const phase = this.phaseForDate(r.date, cycles, avgCycleLength);
      if (!phase) continue;
      const list = phaseMap.get(phase) ?? [];
      list.push(r);
      phaseMap.set(phase, list);
    }

    const phasesOrder = ['menstrual', 'follicular', 'ovulatory', 'luteal'];
    const data: CyclePhasePattern[] = [];
    for (const phase of phasesOrder) {
      const recs = phaseMap.get(phase);
      if (!recs || recs.length === 0) continue;
      // emotion frequency
      const emotionCounts: Record<string, number> = {};
      for (const r of recs) {
        const seen = new Set<string>();
        for (const e of r.emotions ?? []) {
          if (seen.has(e)) continue;
          seen.add(e);
          emotionCounts[e] = (emotionCounts[e] ?? 0) + 1;
        }
      }
      const mostFrequentEmotions = Object.entries(emotionCounts)
        .map(([emotion, count]) => ({ emotion, count }))
        .sort((a, b) => b.count - a.count);

      data.push({
        phase,
        checkIns: recs.length,
        averageStress: this.avg(recs.map((r) => r.stressLevel)),
        averageAnxiety: this.avg(recs.map((r) => r.anxietyLevel)),
        averageEnergy: this.avg(recs.map((r) => r.energyLevel)),
        averageFatigue: this.avg(recs.map((r) => r.fatigueLevel)),
        averageSleepHours: this.avg(recs.map((r) => r.sleepHours)),
        averageWellbeing: this.avg(recs.map((r) => r.wellbeingScore)),
        mostFrequentEmotions,
      });
    }

    const phasedCount = Array.from(phaseMap.values()).reduce((a, b) => a + b.length, 0);
    const insufficientData = cycles.length < 2 || phasedCount < 3;
    return { data, phaseSource: 'estimated', insufficientData };
  }

  private computeAvgCycleLength(cycles: any[]): number | null {
    const sorted = [...cycles].sort((a, b) => (a.startDate < b.startDate ? -1 : 1));
    const lengths: number[] = [];
    for (let i = 1; i < sorted.length; i++) {
      const ms =
        new Date(sorted[i].startDate + 'T00:00:00Z').getTime() -
        new Date(sorted[i - 1].startDate + 'T00:00:00Z').getTime();
      lengths.push(Math.round(ms / 86400000));
    }
    if (lengths.length === 0) return null;
    return lengths.reduce((a, b) => a + b, 0) / lengths.length;
  }

  private phaseForDate(
    date: string,
    cycles: any[],
    avgCycleLength: number | null,
  ): string | null {
    const sorted = [...cycles].sort((a, b) => (a.startDate < b.startDate ? 1 : -1));
    const latest = sorted.find((c) => c.startDate <= date);
    if (!latest) return null;
    const start = latest.startDate;
    const end = latest.endDate;
    if (!end || date <= end) {
      // menstrual if within period
      if (date >= start && (end === null || date <= end)) {
        return 'menstrual';
      }
    }
    if (end && date <= end) return 'menstrual';
    if (avgCycleLength === null) return null;
    const ms =
      new Date(date + 'T00:00:00Z').getTime() -
      new Date(start + 'T00:00:00Z').getTime();
    const cycleDay = Math.round(ms / 86400000) + 1;
    if (cycleDay < 1) return null;
    const ovulationDay = Math.round(avgCycleLength) - 14;
    if (cycleDay >= ovulationDay - 2 && cycleDay <= ovulationDay + 2) return 'ovulatory';
    if (cycleDay <= ovulationDay) return 'follicular';
    return 'luteal';
  }

  async getChatbotHealthContext(
    userId: string,
    options?: HealthContextOptions,
  ): Promise<ChatbotHealthContext> {
    const days = options?.days ?? 30;
    const end = new Date();
    const start = new Date();
    start.setDate(start.getDate() - days);
    const startDate = start.toISOString().slice(0, 10);
    const endDate = end.toISOString().slice(0, 10);
    const records = await this.repository.findAll(userId, { startDate, endDate });

    const recent = records.length > 0 ? records[0] : null;
    const recentCheckIn = recent
      ? { ...recent, journal: options?.includeJournal ? recent.journal : null }
      : null;

    // common triggers
    const triggerCounts: Record<string, number> = {};
    for (const r of records) {
      const seen = new Set<string>();
      for (const t of r.stressTriggers ?? []) {
        if (seen.has(t)) continue;
        seen.add(t);
        triggerCounts[t] = (triggerCounts[t] ?? 0) + 1;
      }
    }
    const commonTriggers = Object.entries(triggerCounts)
      .sort((a, b) => b[1] - a[1])
      .slice(0, 5)
      .map(([t]) => t);

    const moodCounts: Record<string, number> = {};
    for (const r of records) {
      if (r.primaryMood) moodCounts[r.primaryMood] = (moodCounts[r.primaryMood] ?? 0) + 1;
    }
    let mostFrequentMood: string | null = null;
    let max = 0;
    for (const [m, c] of Object.entries(moodCounts)) {
      if (c > max) {
        max = c;
        mostFrequentMood = m;
      }
    }

    return {
      recentCheckIn,
      recentPatterns: {
        averageStress: this.avg(records.map((r) => r.stressLevel)),
        averageSleepHours: this.avg(records.map((r) => r.sleepHours)),
        averageEnergy: this.avg(records.map((r) => r.energyLevel)),
        mostFrequentMood,
        commonTriggers,
      },
      dataAvailability: {
        checkInCount: records.length,
        periodDays: days,
      },
    };
  }

  private todayDateString(timezone?: string): string {
    if (timezone) {
      try {
        const fmt = new Intl.DateTimeFormat('en-CA', {
          timeZone: timezone,
          year: 'numeric',
          month: '2-digit',
          day: '2-digit',
        });
        return fmt.format(new Date());
      } catch {
        // fall through
      }
    }
    return new Date().toISOString().slice(0, 10);
  }

  // aliases for compatibility
  async getRecords(userId: string, filters?: HealthPatternFilters) {
    return this.findAll(userId, filters);
  }
  async getCheckIns(userId: string, filters?: HealthPatternFilters) {
    return this.findAll(userId, filters);
  }
}