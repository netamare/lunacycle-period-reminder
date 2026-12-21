import { Injectable } from '@nestjs/common';
import { CycleRecord } from './interfaces/cycle.interface';
import {
  CurrentCycleInfo,
  CyclePredictions,
  PredictionStatus,
} from './interfaces/prediction.interface';

const INSUFFICIENT_NOTICE =
  'Predictions are estimates based on recorded cycle data. They are not medical advice and must not be used as reliable contraception.';

@Injectable()
export class PredictionService {
  private parseDate(value: string): Date {
    const [year, month, day] = value.split('-').map(Number);
    return new Date(Date.UTC(year, month - 1, day));
  }

  private formatDate(value: Date): string {
    return value.toISOString().slice(0, 10);
  }

  private addDays(value: string, days: number): string {
    const date = this.parseDate(value);
    date.setUTCDate(date.getUTCDate() + days);
    return this.formatDate(date);
  }

  private daysBetween(start: string, end: string): number {
    const ms =
      this.parseDate(end).getTime() - this.parseDate(start).getTime();
    return Math.round(ms / (1000 * 60 * 60 * 24));
  }

  calculatePeriodDuration(record: CycleRecord): number | null {
    if (!record.endDate) {
      return null;
    }
    return this.daysBetween(record.startDate, record.endDate) + 1;
  }

  calculateCycleLengths(records: CycleRecord[]): number[] {
    const sorted = [...records].sort((a, b) =>
      a.startDate < b.startDate ? -1 : 1,
    );
    const lengths: number[] = [];
    for (let i = 1; i < sorted.length; i += 1) {
      lengths.push(this.daysBetween(sorted[i - 1].startDate, sorted[i].startDate));
    }
    return lengths;
  }

  calculateAverageCycleLength(records: CycleRecord[]): number | null {
    const lengths = this.calculateCycleLengths(records);
    if (lengths.length === 0) {
      return null;
    }
    const total = lengths.reduce((sum, value) => sum + value, 0);
    return total / lengths.length;
  }

  calculateAveragePeriodDuration(records: CycleRecord[]): number | null {
    const durations = records
      .map((record) => this.calculatePeriodDuration(record))
      .filter((value): value is number => value !== null);
    if (durations.length === 0) {
      return null;
    }
    const total = durations.reduce((sum, value) => sum + value, 0);
    return total / durations.length;
  }

  calculateCurrentCycleDay(
    records: CycleRecord[],
    today = new Date(),
  ): number | null {
    if (records.length === 0) {
      return null;
    }
    const latest = [...records].sort((a, b) =>
      a.startDate < b.startDate ? 1 : -1,
    )[0];
    const todayString = this.formatDate(today);
    return this.daysBetween(latest.startDate, todayString) + 1;
  }

  calculateCycleVariability(records: CycleRecord[]): number | null {
    const lengths = this.calculateCycleLengths(records);
    if (lengths.length < 2) {
      return null;
    }
    const mean =
      lengths.reduce((sum, value) => sum + value, 0) / lengths.length;
    const variance =
      lengths.reduce((sum, value) => sum + (value - mean) ** 2, 0) /
      lengths.length;
    return Math.sqrt(variance);
  }

  getCurrentCycleInfo(records: CycleRecord[], today = new Date()): CurrentCycleInfo {
    const latest =
      records.length === 0
        ? null
        : [...records].sort((a, b) => (a.startDate < b.startDate ? 1 : -1))[0];

    const averageCycleLength = this.calculateAverageCycleLength(records);
    const averagePeriodDuration = this.calculateAveragePeriodDuration(records);
    const currentCycleDay = this.calculateCurrentCycleDay(records, today);
    const isPeriodOngoing = latest?.endDate === null;

    let phase: string | null = null;
    if (latest) {
      if (isPeriodOngoing || (latest.endDate && latest.endDate >= this.formatDate(today))) {
        phase = 'menstrual';
      } else if (currentCycleDay !== null && averageCycleLength !== null) {
        const ovulationDay = Math.round(averageCycleLength) - 14;
        if (currentCycleDay >= ovulationDay - 2 && currentCycleDay <= ovulationDay + 2) {
          phase = 'ovulation';
        } else if (currentCycleDay <= ovulationDay) {
          phase = 'follicular';
        } else {
          phase = 'luteal';
        }
      }
    }

    const dataStatus: CurrentCycleInfo['dataStatus'] =
      records.length === 0 ? 'none' : records.length < 2 ? 'limited' : 'ok';

    return {
      currentCycleDay,
      lastPeriodStart: latest?.startDate ?? null,
      lastPeriodEnd: latest?.endDate ?? null,
      averageCycleLength,
      averagePeriodDuration,
      isPeriodOngoing,
      phase,
      dataStatus,
    };
  }

  calculatePredictions(records: CycleRecord[]): CyclePredictions {
    const averageCycleLength = this.calculateAverageCycleLength(records);
    const averagePeriodDuration = this.calculateAveragePeriodDuration(records);
    const variability = this.calculateCycleVariability(records);

    let status: PredictionStatus = 'insufficient_data';
    if (records.length === 0) {
      status = 'insufficient_data';
    } else if (records.length === 1) {
      status = 'insufficient_data';
    } else if (records.length === 2) {
      status = 'limited_data';
    } else if (variability !== null && variability >= 7) {
      status = 'irregular';
    } else {
      status = 'ok';
    }

    let predictedNextPeriodStart: string | null = null;
    let estimatedOvulationDate: string | null = null;
    let fertileWindowStart: string | null = null;
    let fertileWindowEnd: string | null = null;

    const latest =
      records.length === 0
        ? null
        : [...records].sort((a, b) => (a.startDate < b.startDate ? 1 : -1))[0];

    if (latest && averageCycleLength !== null && records.length >= 2) {
      predictedNextPeriodStart = this.addDays(
        latest.startDate,
        Math.round(averageCycleLength),
      );
      estimatedOvulationDate = this.addDays(predictedNextPeriodStart, -14);
      fertileWindowStart = this.addDays(estimatedOvulationDate, -5);
      fertileWindowEnd = this.addDays(estimatedOvulationDate, 1);
    }

    return {
      averageCycleLength,
      averagePeriodDuration,
      predictedNextPeriodStart,
      estimatedOvulationDate,
      fertileWindowStart,
      fertileWindowEnd,
      cycleVariability: variability,
      predictionStatus: status,
      notice: INSUFFICIENT_NOTICE,
    };
  }
}
