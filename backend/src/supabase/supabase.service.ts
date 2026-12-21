import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { createClient, SupabaseClient } from '@supabase/supabase-js';

@Injectable()
export class SupabaseService {
  private readonly url: string;
  private readonly anonKey: string;

  constructor(private readonly config: ConfigService) {
    this.url = this.config.get<string>('SUPABASE_URL') ?? '';
    this.anonKey = this.config.get<string>('SUPABASE_ANON_KEY') ?? '';
  }

  private ensureConfigured(): void {
    if (!this.url || !this.anonKey) {
      throw new Error('Supabase is not configured');
    }
  }

  createClient(accessToken?: string): SupabaseClient {
    this.ensureConfigured();
    if (!accessToken) {
      return createClient(this.url, this.anonKey);
    }
    return createClient(this.url, this.anonKey, {
      global: { headers: { Authorization: `Bearer ${accessToken}` } },
    });
  }

  createServiceClient(): SupabaseClient {
    this.ensureConfigured();
    const serviceKey =
      this.config.get<string>('SUPABASE_SERVICE_ROLE_KEY') ?? this.anonKey;
    return createClient(this.url, serviceKey);
  }

  async verifyToken(token: string) {
    const client = this.createClient();
    const { data, error } = await client.auth.getUser(token);
    if (error || !data.user) {
      return null;
    }
    return data.user;
  }
}
