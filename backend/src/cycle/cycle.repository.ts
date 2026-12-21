import { Injectable } from '@nestjs/common';
import { SupabaseService } from '../supabase/supabase.service';
import { CycleRecord, Flow } from './interfaces/cycle.interface';
import { CreateCycleDto } from './dto/create-cycle.dto';
import { UpdateCycleDto } from './dto/update-cycle.dto';

interface CycleRow {
  id: string;
  user_id: string;
  start_date: string;
  end_date: string | null;
  flow: Flow;
  notes: string | null;
  created_at: string;
  updated_at: string;
}

@Injectable()
export class CycleRepository {
  constructor(private readonly supabase: SupabaseService) {}

  private map(row: CycleRow): CycleRecord {
    return {
      id: row.id,
      userId: row.user_id,
      startDate: row.start_date,
      endDate: row.end_date,
      flow: row.flow,
      notes: row.notes ?? undefined,
      createdAt: row.created_at,
      updatedAt: row.updated_at,
    };
  }

  async create(userId: string, dto: CreateCycleDto): Promise<CycleRecord> {
    const client = this.supabase.createServiceClient();
    const { data, error } = await client
      .from('cycles')
      .insert({
        user_id: userId,
        start_date: dto.startDate,
        end_date: dto.endDate ?? null,
        flow: dto.flow,
        notes: dto.notes ?? null,
      })
      .select()
      .single();
    if (error) {
      throw error;
    }
    return this.map(data as CycleRow);
  }

  async findById(userId: string, id: string): Promise<CycleRecord | null> {
    const client = this.supabase.createServiceClient();
    const { data, error } = await client
      .from('cycles')
      .select()
      .eq('user_id', userId)
      .eq('id', id)
      .maybeSingle();
    if (error) {
      throw error;
    }
    return data ? this.map(data as CycleRow) : null;
  }

  async update(
    userId: string,
    id: string,
    dto: UpdateCycleDto,
  ): Promise<CycleRecord> {
    const payload: Record<string, unknown> = {};
    if (dto.startDate !== undefined) payload.start_date = dto.startDate;
    if (dto.endDate !== undefined) payload.end_date = dto.endDate;
    if (dto.flow !== undefined) payload.flow = dto.flow;
    if (dto.notes !== undefined) payload.notes = dto.notes;
    payload.updated_at = new Date().toISOString();

    const client = this.supabase.createServiceClient();
    const { data, error } = await client
      .from('cycles')
      .update(payload)
      .eq('user_id', userId)
      .eq('id', id)
      .select()
      .single();
    if (error) {
      throw error;
    }
    return this.map(data as CycleRow);
  }

  async delete(userId: string, id: string): Promise<void> {
    const client = this.supabase.createServiceClient();
    const { error } = await client
      .from('cycles')
      .delete()
      .eq('user_id', userId)
      .eq('id', id);
    if (error) {
      throw error;
    }
  }

  async findAll(userId: string): Promise<CycleRecord[]> {
    const client = this.supabase.createServiceClient();
    const { data, error } = await client
      .from('cycles')
      .select()
      .eq('user_id', userId)
      .order('start_date', { ascending: false });
    if (error) {
      throw error;
    }
    return (data ?? []).map((row) => this.map(row as CycleRow));
  }

  async list(
    userId: string,
    page: number,
    limit: number,
    startDate?: string,
    endDate?: string,
  ): Promise<{ data: CycleRecord[]; total: number }> {
    const client = this.supabase.createServiceClient();
    let query = client
      .from('cycles')
      .select('*', { count: 'exact' })
      .eq('user_id', userId);
    if (startDate) {
      query = query.gte('start_date', startDate);
    }
    if (endDate) {
      query = query.lte('start_date', endDate);
    }
    const from = (page - 1) * limit;
    const to = from + limit - 1;
    const { data, error, count } = await query
      .order('start_date', { ascending: false })
      .range(from, to);
    if (error) {
      throw error;
    }
    return {
      data: (data ?? []).map((row) => this.map(row as CycleRow)),
      total: count ?? 0,
    };
  }
}
