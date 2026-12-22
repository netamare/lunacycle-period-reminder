export interface SymptomRecord {
  id: string;
  userId: string;
  name: string;
  severity: number;
  durationMinutes: number | null;
  bodyLocation: string | null;
  symptomDate: string;
  notes: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface SymptomFilters {
  name?: string;
  startDate?: string;
  endDate?: string;
}

export interface SymptomHistoryGroup {
  date: string;
  symptoms: SymptomRecord[];
}

export interface SymptomSummary {
  totalRecords: number;
  averageSeverity: number | null;
  mostFrequentSymptom: string | null;
  severeCount: number;
  frequencyByName: Record<string, number>;
  averageSeverityByName: Record<string, number>;
}
