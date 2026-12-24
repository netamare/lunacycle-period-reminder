import { Injectable } from '@nestjs/common';
import { SupabaseService } from '../supabase/supabase.service';
import { HealthPatternRecord, HealthPatternFilters } from './interfaces/health-pattern.interface';
import { CreateHealthPatternDto } from './dto/create-health-pattern.dto';
import { UpdateHealthPatternDto } from './dto/update-health-pattern.dto';

interface HealthPatternRow {
  id: string;
  user_id: string;
  date: string;
  primary_mood: string | null;
  emotions: string[] | null;
  mood_intensity: number | null;
  wellbeing_score: number | null;
  stress_level: number | null;
  anxiety_level: number | null;
  sleep_hours: number | null;
  sleep_quality: number | null;
  energy_level: number | null;
  fatigue_level: number | null;
  stress_triggers: string[] | null;
  focus_level: number | null;
  motivation_level: number | null;
  water_intake_liters: number | null;
  activity_type: string | null;
  activity_minutes: number | null;
  journal: string | null;
  created_at: string;
  updated_at: string;
}

@Injectable()
export class HealthPatternsRepository {
  constructor(private readonly supabase: SupabaseService) {}

  private map(row: HealthPatternRow): HealthPatternRecord {
    return {
      id: row.id,
      userId: row.user_id,
      date: row.date,
      primaryMood: row.primary_mood,
      emotions: row.emotions,
      moodIntensity: row.mood_intensity,
      wellbeingScore: row.wellbeing_score,
      stressLevel: row.stress_level,
      anxietyLevel: row.anxiety_level,
      sleepHours: row.sleep_hours !== null ? Number(row.sleep_hours) : null,
      sleepQuality: row.sleep_quality,
      energyLevel: row.energy_level,
      fatigueLevel: row.fatigue_level,
      stressTriggers: row.stress_triggers,
      focusLevel: row.focus_level,
      motivationLevel: row.motivation_level,
      waterIntakeLiters:
        row.water_intake_liters !== null
          ? Number(row.water_intake_liters)
          : null,
      activityType: row.activity_type,
      activityMinutes: row.activity_minutes,
      journal: row.journal,
      createdAt: row.created_at,
      updatedAt: row.updated_at,
    };
  }

  private applyFilters(query: any, filters?: HealthPatternFilters): any {
    if (filters?.primaryMood) {
      query = query.eq('primary_mood', filters.primaryMood);
    }
    if (filters?.startDate) {
      query = query.gte('date', filters.startDate);
    }
    if (filters?.endDate) {
      query = query.lte('date', filters.endDate);
    }
    return query;
  }

  async create(
    userId: string,
    dto: CreateHealthPatternDto,
  ): Promise<HealthPatternRecord> {
    const client = this.supabase.createServiceClient();
    const { data, error } = await client
      .from('health_patterns')
      .insert({
        user_id: userId,
        date: dto.date,
        primary_mood: dto.primaryMood ?? null,
        emotions: dto.emotions ?? null,
        mood_intensity: dto.moodIntensity ?? null,
        wellbeing_score: dto.wellbeingScore ?? null,
        stress_level: dto.stressLevel ?? null,
        anxiety_level: dto.anxietyLevel ?? null,
        sleep_hours: dto.sleepHours ?? null,
        sleep_quality: dto.sleepQuality ?? null,
        energy_level: dto.energyLevel ?? null,
        fatigue_level: dto.fatigueLevel ?? null,
        stress_triggers: dto.stressTriggers ?? null,
        focus_level: dto.focusLevel ?? null,
        motivation_level: dto.motivationLevel ?? null,
        water_intake_liters: dto.waterIntakeLiters ?? null,
        activity_type: dto.activityType ?? null,
        activity_minutes: dto.activityMinutes ?? null,
        journal: dto.journal ?? null,
      })
      .select()
      .single();
    if (error) throw error;
    return this.map(data as HealthPatternRow);
  }

  async findById(
    userId: string,
    id: string,
  ): Promise<HealthPatternRecord | null> {
    const client = this.supabase.createServiceClient();
    const { data, error } = await client
      .from('health_patterns')
      .select()
      .eq('user_id', userId)
      .eq('id', id)
      .maybeSingle();
    if (error) throw error;
    return data ? this.map(data as HealthPatternRow) : null;
  }

  async findByDate(
    userId: string,
    date: string,
  ): Promise<HealthPatternRecord | null> {
    const client = this.supabase.createServiceClient();
    const { data, error } = await client
      .from('health_patterns')
      .select()
      .eq('user_id', userId)
      .eq('date', date)
      .maybeSingle();
    if (error) throw error;
    return data ? this.map(data as HealthPatternRow) : null;
  }

  async update(
    userId: string,
    id: string,
    dto: UpdateHealthPatternDto,
  ): Promise<HealthPatternRecord> {
    const payload: Record<string, unknown> = {};
    if (dto.date !== undefined) payload.date = dto.date;
    if (dto.primaryMood !== undefined) payload.primary_mood = dto.primaryMood;
    if (dto.emotions !== undefined) payload.emotions = dto.emotions;
    if (dto.moodIntensity !== undefined) payload.mood_intensity = dto.moodIntensity;
    if (dto.wellbeingScore !== undefined) payload.wellbeing_score = dto.wellbeingScore;
    if (dto.stressLevel !== undefined) payload.stress_level = dto.stressLevel;
    if (dto.anxietyLevel !== undefined) payload.anxiety_level = dto.anxietyLevel;
    if (dto.sleepHours !== undefined) payload.sleep_hours = dto.sleepHours;
    if (dto.sleepQuality !== undefined) payload.sleep_quality = dto.sleepQuality;
    if (dto.energyLevel !== undefined) payload.energy_level = dto.energyLevel;
    if (dto.fatigueLevel !== undefined) payload.fatigue_level = dto.fatigueLevel;
    if (dto.stressTriggers !== undefined) payload.stress_triggers = dto.stressTriggers;
    if (dto.focusLevel !== undefined) payload.focus_level = dto.focusLevel;
    if (dto.motivationLevel !== undefined) payload.motivation_level = dto.motivationLevel;
    if (dto.waterIntakeLiters !== undefined)
      payload.water_intake_liters = dto.waterIntakeLiters;
    if (dto.activityType !== undefined) payload.activity_type = dto.activityType;
    if (dto.activityMinutes !== undefined) payload.activity_minutes = dto.activityMinutes;
    if (dto.journal !== undefined) payload.journal = dto.journal;
    payload.updated_at = new Date().toISOString();

    const client = this.supabase.createServiceClient();
    const { data, error } = await client
      .from('health_patterns')
      .update(payload)
      .eq('user_id', userId)
      .eq('id', id)
      .select()
      .single();
    if (error) throw error;
    return this.map(data as HealthPatternRow);
  }

  async delete(userId: string, id: string): Promise<void> {
    const client = this.supabase.createServiceClient();
    const { error } = await client
      .from('health_patterns')
      .delete()
      .eq('user_id', userId)
      .eq('id', id);
    if (error) throw error;
  }

  async findAll(
    userId: string,
    filters?: HealthPatternFilters,
  ): Promise<HealthPatternRecord[]> {
    const client = this.supabase.createServiceClient();
    let query = client.from('health_patterns').select().eq('user_id', userId);
    query = this.applyFilters(query, filters);
    const { data, error } = await query.order('date', { ascending: false });
    if (error) throw error;
    return (data ?? []).map((row) => this.map(row as HealthPatternRow));
  }

  async list(
    userId: string,
    page: number,
    limit: number,
    filters?: HealthPatternFilters,
  ): Promise<{ data: HealthPatternRecord[]; total: number }> {
    const client = this.supabase.createServiceClient();
    let query = client
      .from('health_patterns')
      .select('*', { count: 'exact' })
      .eq('user_id', userId);
    query = this.applyFilters(query, filters);
    const from = (page - 1) * limit;
    const to = from + limit - 1;
    const { data, error, count } = await query
      .order('date', { ascending: false })
      .order('created_at', { ascending: false })
      .range(from, to);
    if (error) throw error;
    return {
      data: (data ?? []).map((row) => this.map(row as HealthPatternRow)),
      total: count ?? 0,
    };
  }
}