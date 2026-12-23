import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { SupabaseModule } from '../supabase/supabase.module';
import { CycleModule } from '../cycle/cycle.module';
import { HealthPatternsController } from './health-patterns.controller';
import { HealthPatternsRepository } from './health-patterns.repository';
import { HealthPatternsService } from './health-patterns.service';

@Module({
  imports: [AuthModule, SupabaseModule, CycleModule],
  controllers: [HealthPatternsController],
  providers: [HealthPatternsRepository, HealthPatternsService],
  exports: [HealthPatternsService],
})
export class HealthPatternsModule {}