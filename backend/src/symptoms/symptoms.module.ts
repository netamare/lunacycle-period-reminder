import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { SupabaseModule } from '../supabase/supabase.module';
import { SymptomsController } from './symptoms.controller';
import { SymptomsRepository } from './symptoms.repository';
import { SymptomsService } from './symptoms.service';

@Module({
  imports: [AuthModule, SupabaseModule],
  controllers: [SymptomsController],
  providers: [SymptomsRepository, SymptomsService],
  exports: [SymptomsService],
})
export class SymptomsModule {}
