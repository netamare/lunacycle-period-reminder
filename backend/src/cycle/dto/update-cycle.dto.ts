import { IsDateString, IsEnum, IsOptional, IsString, MaxLength } from 'class-validator';

import { Flow } from './create-cycle.dto';

export class UpdateCycleDto {
  @IsOptional()
  @IsDateString()
  startDate?: string;

  @IsOptional()
  @IsDateString()
  endDate?: string | null;

  @IsOptional()
  @IsEnum(Flow)
  flow?: Flow;

  @IsOptional()
  @IsString()
  @MaxLength(1000)
  notes?: string;
}
