import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { SupabaseModule } from '../supabase/supabase.module';
import { CycleModule } from '../cycle/cycle.module';
import { SymptomsModule } from '../symptoms/symptoms.module';
import { HealthPatternsModule } from '../health-patterns/health-patterns.module';
import { SexualHealthController } from './sexual-health.controller';
import { SexualHealthRepository } from './sexual-health.repository';
import { SexualHealthService } from './sexual-health.service';
import { SexualHealthContextService } from './sexual-health-context.service';
import { SexualHealthQuestioningService } from './sexual-health-questioning.service';

@Module({
  imports: [
    AuthModule,
    SupabaseModule,
    CycleModule,
    SymptomsModule,
    HealthPatternsModule,
  ],
  controllers: [SexualHealthController],
  providers: [
    SexualHealthRepository,
    SexualHealthService,
    SexualHealthContextService,
    SexualHealthQuestioningService,
  ],
  exports: [
    SexualHealthService,
    SexualHealthContextService,
    SexualHealthQuestioningService,
  ],
})
export class SexualHealthModule {}
