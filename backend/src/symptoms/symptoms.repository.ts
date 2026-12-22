import { Injectable } from '@nestjs/common';
import { SupabaseService } from '../supabase/supabase.service';
import { SymptomRecord, SymptomFilters } from './interfaces/symptom.interface';
import { CreateSymptomDto } from './dto/create-symptom.dto';
import { UpdateSymptomDto } from './dto/update-symptom.dto';

interface SymptomRow {
  id: string;
  user_id: string;
  name: string;
  severity: number;
  duration_minutes: number | null;
  body_location: string | null;
  symptom_date: string;
  notes: string | null;
  created_at: string;
  updated_at: string;
}

@Injectable()
export class SymptomsRepository {
  constructor(private readonly supabase: SupabaseService) {}

  private map(row: SymptomRow): SymptomRecord {
    return {
      id: row.id,
      userId: row.user_id,
      name: row.name,
      severity: row.severity,
      durationMinutes: row.duration_minutes,
      bodyLocation: row.body_location,
      symptomDate: row.symptom_date,
      notes: row.notes,
      createdAt: row.created_at,
      updatedAt: row.updated_at,
    };
  }

  private applyFilters(query: any, filters?: SymptomFilters): any {
    if (filters?.name) {
      query = query.ilike('name', `%${filters.name}%`);
    }
    if (filters?.startDate) {
      query = query.gte('symptom_date', filters.startDate);
    }
    if (filters?.endDate) {
      query = query.lte('symptom_date', filters.endDate);
    }
    return query;
  }

  async create(userId: string, dto: CreateSymptomDto): Promise<SymptomRecord> {
    const client = this.supabase.createServiceClient();
    const { data, error } = await client
      .from('symptoms')
      .insert({
        user_id: userId,
        name: dto.name,
        severity: dto.severity,
        duration_minutes: dto.durationMinutes ?? null,
        body_location: dto.bodyLocation ?? null,
        symptom_date: dto.symptomDate,
        notes: dto.notes ?? null,
      })
      .select()
      .single();
    if (error) throw error;
    return this.map(data as SymptomRow);
  }

  async findById(userId: string, id: string): Promise<SymptomRecord | null> {
    const client = this.supabase.createServiceClient();
    const { data, error } = await client
      .from('symptoms')
      .select()
      .eq('user_id', userId)
      .eq('id', id)
      .maybeSingle();
    if (error) throw error;
    return data ? this.map(data as SymptomRow) : null;
  }

  async update(
    userId: string,
    id: string,
    dto: UpdateSymptomDto,
  ): Promise<SymptomRecord> {
    const payload: Record<string, unknown> = {};
    if (dto.name !== undefined) payload.name = dto.name;
    if (dto.severity !== undefined) payload.severity = dto.severity;
    if (dto.durationMinutes !== undefined)
      payload.duration_minutes = dto.durationMinutes;
    if (dto.bodyLocation !== undefined) payload.body_location = dto.bodyLocation;
    if (dto.symptomDate !== undefined) payload.symptom_date = dto.symptomDate;
    if (dto.notes !== undefined) payload.notes = dto.notes;
    payload.updated_at = new Date().toISOString();

    const client = this.supabase.createServiceClient();
    const { data, error } = await client
      .from('symptoms')
      .update(payload)
      .eq('user_id', userId)
      .eq('id', id)
      .select()
      .single();
    if (error) throw error;
    return this.map(data as SymptomRow);
  }

  async delete(userId: string, id: string): Promise<void> {
    const client = this.supabase.createServiceClient();
    const { error } = await client
      .from('symptoms')
      .delete()
      .eq('user_id', userId)
      .eq('id', id);
    if (error) throw error;
  }

  async findAll(
    userId: string,
    filters?: SymptomFilters,
  ): Promise<SymptomRecord[]> {
    const client = this.supabase.createServiceClient();
    let query = client
      .from('symptoms')
      .select()
      .eq('user_id', userId);
    query = this.applyFilters(query, filters);
    const { data, error } = await query.order('symptom_date', {
      ascending: false,
    });
    if (error) throw error;
    return (data ?? []).map((row) => this.map(row as SymptomRow));
  }

  async list(
    userId: string,
    page: number,
    limit: number,
    filters?: SymptomFilters,
  ): Promise<{ data: SymptomRecord[]; total: number }> {
    const client = this.supabase.createServiceClient();
    let query = client
      .from('symptoms')
      .select('*', { count: 'exact' })
      .eq('user_id', userId);
    query = this.applyFilters(query, filters);
    const from = (page - 1) * limit;
    const to = from + limit - 1;
    const { data, error, count } = await query
      .order('symptom_date', { ascending: false })
      .order('created_at', { ascending: false })
      .range(from, to);
    if (error) throw error;
    return {
      data: (data ?? []).map((row) => this.map(row as SymptomRow)),
      total: count ?? 0,
    };
  }
}
