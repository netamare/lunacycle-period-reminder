import { IsDateString, IsEnum, IsOptional, Validate } from 'class-validator';
import { ValidDateRangeConstraint } from '../validators/date-range.validator';

export enum TrendPeriod {
  DAILY = 'daily',
  WEEKLY = 'weekly',
  MONTHLY = 'monthly',
}

export class HealthPatternTrendsDto {
  @IsOptional()
  @IsEnum(TrendPeriod)
  period?: TrendPeriod = TrendPeriod.WEEKLY;

  @IsOptional()
  @IsDateString()
  @Validate(ValidDateRangeConstraint)
  startDate?: string;

  @IsOptional()
  @IsDateString()
  endDate?: string;
}