import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { SupabaseModule } from '../supabase/supabase.module';
import { SexualHealthModule } from '../sexual-health/sexual-health.module';
import { SexualSupportController } from './sexual-support.controller';
import { SexualSupportService } from './services/sexual-support.service';
import { SexualSupportSessionService } from './services/sexual-support-session.service';
import { SexualSupportIntentService } from './services/sexual-support-intent.service';
import { SexualSupportSafetyService } from './services/sexual-support-safety.service';

@Module({
  imports: [AuthModule, SupabaseModule, SexualHealthModule],
  controllers: [SexualSupportController],
  providers: [
    SexualSupportService,
    SexualSupportSessionService,
    SexualSupportIntentService,
    SexualSupportSafetyService,
  ],
  exports: [SexualSupportService],
})
export class SexualSupportModule {}
