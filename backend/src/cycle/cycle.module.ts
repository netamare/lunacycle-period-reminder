import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { SupabaseModule } from '../supabase/supabase.module';
import { CycleController } from './cycle.controller';
import { CycleRepository } from './cycle.repository';
import { CycleService } from './cycle.service';
import { PredictionService } from './prediction.service';

@Module({
  imports: [AuthModule, SupabaseModule],
  controllers: [CycleController],
  providers: [CycleRepository, CycleService, PredictionService],
  exports: [CycleService, PredictionService],
})
export class CycleModule {}
