import { IsDateString, IsEnum, IsOptional, IsString, MaxLength } from 'class-validator';

export enum Flow {
  SPOTTING = 'spotting',
  LIGHT = 'light',
  MEDIUM = 'medium',
  HEAVY = 'heavy',
}

export class CreateCycleDto {
  @IsDateString()
  startDate!: string;

  @IsOptional()
  @IsDateString()
  endDate?: string;

  @IsEnum(Flow)
  flow!: Flow;

  @IsOptional()
  @IsString()
  @MaxLength(1000)
  notes?: string;
}
