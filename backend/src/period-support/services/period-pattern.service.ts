import { Injectable } from '@nestjs/common';
import { CycleRecord } from '../../cycle/interfaces/cycle.interface';

@Injectable()
export class PeriodPatternService {
  analyze(records: CycleRecord[]): { patterns: string[] } {
    const patterns: string[] = [];
    const sorted = [...records].sort((a, b) => a.startDate < b.startDate ? -1 : 1);
    if (sorted.length < 3) {
      return { patterns: ['Not enough history to detect patterns.'] };
    }
    const lengths: number[] = [];
    for (let i = 1; i < sorted.length; i += 1) {
      const prev = new Date(sorted[i - 1].startDate + 'T00:00:00Z').getTime();
      const curr = new Date(sorted[i].startDate + 'T00:00:00Z').getTime();
      lengths.push(Math.round((curr - prev) / 86400000));
    }
    const recent = lengths.slice(-3);
    const earlier = lengths.slice(0, Math.max(1, lengths.length - 3));
    const avgRecent = recent.reduce((a, b) => a + b, 0) / recent.length;
    const avgEarlier = earlier.reduce((a, b) => a + b, 0) / earlier.length;
    if (avgRecent - avgEarlier >= 3) {
      patterns.push('Your recent cycles are longer than your earlier cycles.');
    } else if (avgEarlier - avgRecent >= 3) {
      patterns.push('Your recent cycles are shorter than your earlier cycles.');
    } else {
      patterns.push('Your cycle length has been relatively stable.');
    }
    const variability = Math.max(...lengths) - Math.min(...lengths);
    if (variability >= 7) {
      patterns.push('Your cycle length varies by ' + variability + ' days or more.');
    }
    return { patterns };
  }
}
