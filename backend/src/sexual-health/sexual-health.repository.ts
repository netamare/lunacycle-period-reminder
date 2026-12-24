import { Injectable } from '@nestjs/common';
import { SupabaseService } from '../supabase/supabase.service';
import {
  SexualHealthCheckInFilters,
  SexualHealthCheckInRecord,
  SexualHealthPreferencesRecord,
} from './interfaces/sexual-health.interface';
import { CreateSexualHealthCheckInDto } from './dto/create-checkin.dto';
import { UpdateSexualHealthCheckInDto } from './dto/update-checkin.dto';
import { UpdateSexualHealthPreferencesDto } from './dto/preferences.dto';

interface CheckInRow {
  id: string;
  user_id: string;
  date: string;
  activity_occurred: boolean | null;
  protection_used: boolean | null;
  protection_methods: string[] | null;
  contraception_methods: string[] | null;
  missed_doses: boolean | null;
  protection_failure: boolean | null;
  emergency_contraception_used: boolean | null;
  pregnancy_concern: boolean | null;
  possible_sperm_exposure: boolean | null;
  pregnancy_test_status: string | null;
  pregnancy_intention: string | null;
  pain_experienced: boolean | null;
  pain_severity: number | null;
  pain_location: string | null;
  pain_timing: string | null;
  pain_duration_minutes: number | null;
  bleeding_after_activity: boolean | null;
  recurring_discomfort: boolean | null;
  symptoms: string[] | null;
  symptom_onset_date: string | null;
  symptom_severity: number | null;
  symptom_duration_days: number | null;
  desire_level: number | null;
  desire_change: string | null;
  desire_concerns: boolean | null;
  desire_factors: string[] | null;
  emotional_comfort: number | null;
  emotions: string[] | null;
  anxiety_level: number | null;
  felt_safe: boolean | null;
  relationship_concerns: boolean | null;
  consent_status: string | null;
  safety_concern: boolean | null;
  safety_notes: string | null;
  last_screening_date: string | null;
  screening_concerns: boolean | null;
  interested_in_testing_info: boolean | null;
  private_notes: string | null;
  created_at: string;
  updated_at: string;
}

interface PreferencesRow {
  user_id: string;
  pregnancy_intention: string | null;
  ai_personalization_enabled: boolean;
  ai_context_window_days: number;
  ai_include_private_notes: boolean;
  screening_reminders_enabled: boolean;
  created_at: string;
  updated_at: string;
}

const COLUMN_TO_PROPERTY: Record<string, string> = {
  activity_occurred: 'activityOccurred',
  protection_used: 'protectionUsed',
  protection_methods: 'protectionMethods',
  contraception_methods: 'contraceptionMethods',
  missed_doses: 'missedDoses',
  protection_failure: 'protectionFailure',
  emergency_contraception_used: 'emergencyContraceptionUsed',
  pregnancy_concern: 'pregnancyConcern',
  possible_sperm_exposure: 'possibleSpermExposure',
  pregnancy_test_status: 'pregnancyTestStatus',
  pregnancy_intention: 'pregnancyIntention',
  pain_experienced: 'painExperienced',
  pain_severity: 'painSeverity',
  pain_location: 'painLocation',
  pain_timing: 'painTiming',
  pain_duration_minutes: 'painDurationMinutes',
  bleeding_after_activity: 'bleedingAfterActivity',
  recurring_discomfort: 'recurringDiscomfort',
  symptoms: 'symptoms',
  symptom_onset_date: 'symptomOnsetDate',
  symptom_severity: 'symptomSeverity',
  symptom_duration_days: 'symptomDurationDays',
  desire_level: 'desireLevel',
  desire_change: 'desireChange',
  desire_concerns: 'desireConcerns',
  desire_factors: 'desireFactors',
  emotional_comfort: 'emotionalComfort',
  emotions: 'emotions',
  anxiety_level: 'anxietyLevel',
  felt_safe: 'feltSafe',
  relationship_concerns: 'relationshipConcerns',
  consent_status: 'consentStatus',
  safety_concern: 'safetyConcern',
  safety_notes: 'safetyNotes',
  last_screening_date: 'lastScreeningDate',
  screening_concerns: 'screeningConcerns',
  interested_in_testing_info: 'interestedInTestingInfo',
  private_notes: 'privateNotes',
};

@Injectable()
export class SexualHealthRepository {
  constructor(private readonly supabase: SupabaseService) {}

  private map(row: CheckInRow): SexualHealthCheckInRecord {
    return {
      id: row.id,
      userId: row.user_id,
      date: row.date,
      activityOccurred: row.activity_occurred,
      protectionUsed: row.protection_used,
      protectionMethods: row.protection_methods,
      contraceptionMethods: row.contraception_methods,
      missedDoses: row.missed_doses,
      protectionFailure: row.protection_failure,
      emergencyContraceptionUsed: row.emergency_contraception_used,
      pregnancyConcern: row.pregnancy_concern,
      possibleSpermExposure: row.possible_sperm_exposure,
      pregnancyTestStatus: row.pregnancy_test_status,
      pregnancyIntention: row.pregnancy_intention,
      painExperienced: row.pain_experienced,
      painSeverity: row.pain_severity,
      painLocation: row.pain_location,
      painTiming: row.pain_timing,
      painDurationMinutes: row.pain_duration_minutes,
      bleedingAfterActivity: row.bleeding_after_activity,
      recurringDiscomfort: row.recurring_discomfort,
      symptoms: row.symptoms,
      symptomOnsetDate: row.symptom_onset_date,
      symptomSeverity: row.symptom_severity,
      symptomDurationDays: row.symptom_duration_days,
      desireLevel: row.desire_level,
      desireChange: row.desire_change,
      desireConcerns: row.desire_concerns,
      desireFactors: row.desire_factors,
      emotionalComfort: row.emotional_comfort,
      emotions: row.emotions,
      anxietyLevel: row.anxiety_level,
      feltSafe: row.felt_safe,
      relationshipConcerns: row.relationship_concerns,
      consentStatus: row.consent_status,
      safetyConcern: row.safety_concern,
      safetyNotes: row.safety_notes,
      lastScreeningDate: row.last_screening_date,
      screeningConcerns: row.screening_concerns,
      interestedInTestingInfo: row.interested_in_testing_info,
      privateNotes: row.private_notes,
      createdAt: row.created_at,
      updatedAt: row.updated_at,
    };
  }

  private mapPreferences(row: PreferencesRow): SexualHealthPreferencesRecord {
    return {
      userId: row.user_id,
      pregnancyIntention: row.pregnancy_intention,
      aiPersonalizationEnabled: row.ai_personalization_enabled,
      aiContextWindowDays: row.ai_context_window_days,
      aiIncludePrivateNotes: row.ai_include_private_notes,
      screeningRemindersEnabled: row.screening_reminders_enabled,
      createdAt: row.created_at,
      updatedAt: row.updated_at,
    };
  }

  private applyFilters(
    query: any,
    filters?: SexualHealthCheckInFilters,
  ): any {
    if (filters?.startDate) query = query.gte('date', filters.startDate);
    if (filters?.endDate) query = query.lte('date', filters.endDate);
    if (filters?.activityOccurred !== undefined) {
      query = query.eq('activity_occurred', filters.activityOccurred);
    }
    if (filters?.pregnancyConcern !== undefined) {
      query = query.eq('pregnancy_concern', filters.pregnancyConcern);
    }
    if (filters?.consentStatus) {
      query = query.eq('consent_status', filters.consentStatus);
    }
    if (filters?.hasSymptoms !== undefined) {
      query = filters.hasSymptoms
        ? query.not('symptoms', 'is', null)
        : query.is('symptoms', null);
    }
    return query;
  }

  async create(
    userId: string,
    dto: CreateSexualHealthCheckInDto,
  ): Promise<SexualHealthCheckInRecord> {
    const client = this.supabase.createServiceClient();
    const payload: Record<string, unknown> = { user_id: userId, date: dto.date };
    const dtoRecord = dto as unknown as Record<string, unknown>;
    for (const [column, property] of Object.entries(COLUMN_TO_PROPERTY)) {
      if (dtoRecord[property] !== undefined) {
        payload[column] = dtoRecord[property] ?? null;
      }
    }
    const { data, error } = await client
      .from('sexual_health_checkins')
      .insert(payload)
      .select()
      .single();
    if (error) throw error;
    return this.map(data as CheckInRow);
  }

  async findById(
    userId: string,
    id: string,
  ): Promise<SexualHealthCheckInRecord | null> {
    const client = this.supabase.createServiceClient();
    const { data, error } = await client
      .from('sexual_health_checkins')
      .select()
      .eq('user_id', userId)
      .eq('id', id)
      .maybeSingle();
    if (error) throw error;
    return data ? this.map(data as CheckInRow) : null;
  }

  async findByDate(
    userId: string,
    date: string,
  ): Promise<SexualHealthCheckInRecord[]> {
    const client = this.supabase.createServiceClient();
    const { data, error } = await client
      .from('sexual_health_checkins')
      .select()
      .eq('user_id', userId)
      .eq('date', date)
      .order('created_at', { ascending: false });
    if (error) throw error;
    return (data ?? []).map((row) => this.map(row as CheckInRow));
  }

  async update(
    userId: string,
    id: string,
    dto: UpdateSexualHealthCheckInDto,
  ): Promise<SexualHealthCheckInRecord> {
    const payload: Record<string, unknown> = {};
    const dtoRecord = dto as unknown as Record<string, unknown>;
    for (const [column, property] of Object.entries(COLUMN_TO_PROPERTY)) {
      if (dtoRecord[property] !== undefined) {
        payload[column] = dtoRecord[property] ?? null;
      }
    }
    if (dto.date !== undefined) payload.date = dto.date;
    payload.updated_at = new Date().toISOString();

    const client = this.supabase.createServiceClient();
    const { data, error } = await client
      .from('sexual_health_checkins')
      .update(payload)
      .eq('user_id', userId)
      .eq('id', id)
      .select()
      .single();
    if (error) throw error;
    return this.map(data as CheckInRow);
  }

  async delete(userId: string, id: string): Promise<void> {
    const client = this.supabase.createServiceClient();
    const { error } = await client
      .from('sexual_health_checkins')
      .delete()
      .eq('user_id', userId)
      .eq('id', id);
    if (error) throw error;
  }

  async findAll(
    userId: string,
    filters?: SexualHealthCheckInFilters,
  ): Promise<SexualHealthCheckInRecord[]> {
    const client = this.supabase.createServiceClient();
    let query = client
      .from('sexual_health_checkins')
      .select()
      .eq('user_id', userId);
    query = this.applyFilters(query, filters);
    const { data, error } = await query
      .order('date', { ascending: false })
      .order('created_at', { ascending: false });
    if (error) throw error;
    return (data ?? []).map((row) => this.map(row as CheckInRow));
  }

  async list(
    userId: string,
    page: number,
    limit: number,
    filters?: SexualHealthCheckInFilters,
  ): Promise<{ data: SexualHealthCheckInRecord[]; total: number }> {
    const client = this.supabase.createServiceClient();
    let query = client
      .from('sexual_health_checkins')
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
      data: (data ?? []).map((row) => this.map(row as CheckInRow)),
      total: count ?? 0,
    };
  }

  async findPreferences(
    userId: string,
  ): Promise<SexualHealthPreferencesRecord | null> {
    const client = this.supabase.createServiceClient();
    const { data, error } = await client
      .from('sexual_health_preferences')
      .select()
      .eq('user_id', userId)
      .maybeSingle();
    if (error) throw error;
    return data ? this.mapPreferences(data as PreferencesRow) : null;
  }

  async upsertPreferences(
    userId: string,
    dto: UpdateSexualHealthPreferencesDto,
  ): Promise<SexualHealthPreferencesRecord> {
    const client = this.supabase.createServiceClient();
    const payload: Record<string, unknown> = {
      user_id: userId,
      updated_at: new Date().toISOString(),
    };
    if (dto.pregnancyIntention !== undefined) {
      payload.pregnancy_intention = dto.pregnancyIntention ?? null;
    }
    if (dto.aiPersonalizationEnabled !== undefined) {
      payload.ai_personalization_enabled = dto.aiPersonalizationEnabled;
    }
    if (dto.aiContextWindowDays !== undefined) {
      payload.ai_context_window_days = dto.aiContextWindowDays;
    }
    if (dto.aiIncludePrivateNotes !== undefined) {
      payload.ai_include_private_notes = dto.aiIncludePrivateNotes;
    }
    if (dto.screeningRemindersEnabled !== undefined) {
      payload.screening_reminders_enabled = dto.screeningRemindersEnabled;
    }
    const { data, error } = await client
      .from('sexual_health_preferences')
      .upsert(payload, { onConflict: 'user_id' })
      .select()
      .single();
    if (error) throw error;
    return this.mapPreferences(data as PreferencesRow);
  }
}
