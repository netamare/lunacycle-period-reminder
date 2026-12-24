import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { SupabaseModule } from '../supabase/supabase.module';
import { CycleModule } from '../cycle/cycle.module';
import { SymptomsModule } from '../symptoms/symptoms.module';
import { PeriodSupportController } from './period-support.controller';
import { PeriodSupportService } from './services/period-support.service';
import { PeriodSupportContextService } from './services/period-context.service';
import { CycleAnalyticsService } from './services/cycle-analytics.service';
import { IntentDetectionService } from './services/intent-detection.service';
import { QuestionEngineService } from './services/question-engine.service';
import { PeriodPatternService } from './services/period-pattern.service';
import { ConversationStateService } from './services/conversation-state.service';

@Module({
  imports: [AuthModule, SupabaseModule, CycleModule, SymptomsModule],
  controllers: [PeriodSupportController],
  providers: [
    PeriodSupportService,
    PeriodSupportContextService,
    CycleAnalyticsService,
    IntentDetectionService,
    QuestionEngineService,
    PeriodPatternService,
    ConversationStateService,
  ],
  exports: [PeriodSupportService],
})
export class PeriodSupportModule {}
