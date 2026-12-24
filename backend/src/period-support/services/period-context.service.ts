import { Injectable } from '@nestjs/common';
import { CycleService } from '../../cycle/cycle.service';
import { SymptomsService } from '../../symptoms/symptoms.service';
import { CycleRecord } from '../../cycle/interfaces/cycle.interface';
import { CycleAnalyticsService } from './cycle-analytics.service';

@Injectable()
export class PeriodSupportContextService {
  constructor(
    private readonly cycleService: CycleService,
    private readonly symptomsService: SymptomsService,
    private readonly analytics: CycleAnalyticsService,
  ) {}

  async getCycleRecords(userId: string): Promise<CycleRecord[]> {
    try {
      return await this.cycleService.getCycleHistory(userId);
    } catch {
      return [];
    }
  }

  async getRecentSymptoms(userId: string): Promise<{ name: string; date: string }[]> {
    try {
      const symptoms = await this.symptomsService.getRecentSymptoms(userId, 20);
      return symptoms.map((s) => ({ name: s.name, date: s.symptomDate }));
    } catch {
      return [];
    }
  }

  async buildContext(userId: string) {
    const records = await this.getCycleRecords(userId);
    const symptoms = await this.getRecentSymptoms(userId);
    const analytics = this.analytics.analyze(records);
    const lastPeriod = this.analytics.lastPeriod(records);
    return { records, symptoms, analytics, lastPeriod };
  }
}
