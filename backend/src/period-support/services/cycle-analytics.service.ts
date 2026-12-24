import { Injectable } from '@nestjs/common';
import { PredictionService } from '../../cycle/prediction.service';
import { CycleRecord } from '../../cycle/interfaces/cycle.interface';
import {
  CycleAnalyticsResult,
  LastPeriodInfo,
} from '../interfaces/period-support.interface';

@Injectable()
export class CycleAnalyticsService {
  constructor(private readonly prediction: PredictionService) {}

  private parseDate(value: string): Date {
    const [year, month, day] = value.split('-').map(Number);
    return new Date(Date.UTC(year, month - 1, day));
  }

  private daysBetween(start: string, end: string): number {
    const ms = this.parseDate(end).getTime() - this.parseDate(start).getTime();
    return Math.round(ms / (1000 * 60 * 60 * 24));
  }

  private median(values: number[]): number | null {
    if (values.length === 0) return null;
    const sorted = [...values].sort((a, b) => a - b);
    const mid = Math.floor(sorted.length / 2);
    if (sorted.length % 2 === 0) {
      return (sorted[mid - 1] + sorted[mid]) / 2;
    }
    return sorted[mid];
  }

  analyze(records: CycleRecord[]): CycleAnalyticsResult {
    const sorted = [...records].sort((a, b) =>
      a.startDate < b.startDate ? -1 : 1,
    );
    const cycleLengths = this.prediction.calculateCycleLengths(records);
    const periodDurations = records
      .map((r) => this.prediction.calculatePeriodDuration(r))
      .filter((v): v is number => v !== null);

    const recentCycleLengths = cycleLengths.slice(-6);
    const recentPeriodDurations = periodDurations.slice(-6);

    return {
      averageCycleLength: this.prediction.calculateAverageCycleLength(records),
      shortestCycle:
        cycleLengths.length > 0 ? Math.min(...cycleLengths) : null,
      longestCycle:
        cycleLengths.length > 0 ? Math.max(...cycleLengths) : null,
      medianCycleLength: this.median(cycleLengths),
      recentCycleLengths,
      cycleVariability: this.prediction.calculateCycleVariability(records),
      validCycleCount: cycleLengths.length,
      averagePeriodDuration:
        this.prediction.calculateAveragePeriodDuration(records),
      shortestPeriod:
        periodDurations.length > 0 ? Math.min(...periodDurations) : null,
      longestPeriod:
        periodDurations.length > 0 ? Math.max(...periodDurations) : null,
      recentPeriodDurations,
    };
  }

  lastPeriod(records: CycleRecord[], today = new Date()): LastPeriodInfo {
    const latest =
      records.length === 0
        ? null
        : [...records].sort((a, b) =>
            a.startDate < b.startDate ? 1 : -1,
          )[0];

    if (!latest) {
      return {
        startDate: null,
        endDate: null,
        durationDays: null,
        daysSinceStart: null,
        daysSinceEnd: null,
        flow: null,
        symptoms: [],
        periodOngoing: false,
      };
    }

    const todayString = today.toISOString().slice(0, 10);
    const duration = this.prediction.calculatePeriodDuration(latest);
    return {
      startDate: latest.startDate,
      endDate: latest.endDate,
      durationDays: duration,
      daysSinceStart: this.daysBetween(latest.startDate, todayString),
      daysSinceEnd: latest.endDate
        ? this.daysBetween(latest.endDate, todayString)
        : null,
      flow: latest.flow ?? null,
      symptoms: [],
      periodOngoing: latest.endDate === null,
    };
  }
}
