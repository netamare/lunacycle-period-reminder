export type PredictionStatus =
  | 'insufficient_data'
  | 'limited_data'
  | 'ok'
  | 'irregular';

export interface CyclePredictions {
  averageCycleLength: number | null;
  averagePeriodDuration: number | null;
  predictedNextPeriodStart: string | null;
  estimatedOvulationDate: string | null;
  fertileWindowStart: string | null;
  fertileWindowEnd: string | null;
  cycleVariability: number | null;
  predictionStatus: PredictionStatus;
  notice: string;
}

export interface CurrentCycleInfo {
  currentCycleDay: number | null;
  lastPeriodStart: string | null;
  lastPeriodEnd: string | null;
  averageCycleLength: number | null;
  averagePeriodDuration: number | null;
  isPeriodOngoing: boolean;
  phase: string | null;
  dataStatus: 'none' | 'limited' | 'ok';
}
