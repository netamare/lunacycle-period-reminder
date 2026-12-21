export type Flow = 'spotting' | 'light' | 'medium' | 'heavy';

export interface CycleRecord {
  id: string;
  userId: string;
  startDate: string;
  endDate: string | null;
  flow: Flow;
  notes?: string;
  createdAt: string;
  updatedAt: string;
}
