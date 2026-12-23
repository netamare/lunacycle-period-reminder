import {
  ArrayMaxSize,
  ArrayUnique,
  IsArray,
  IsDateString,
  IsEnum,
  IsInt,
  IsNumber,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import { Mood } from '../enums/mood.enum';
import { Emotion } from '../enums/emotion.enum';
import { StressTrigger } from '../enums/stress-trigger.enum';
import { ActivityType } from '../enums/activity-type.enum';

export class UpdateHealthPatternDto {
  @IsOptional()
  @IsDateString()
  date?: string;

  @IsOptional()
  @IsEnum(Mood)
  primaryMood?: Mood | null;

  @IsOptional()
  @IsArray()
  @ArrayUnique()
  @ArrayMaxSize(20)
  @IsEnum(Emotion, { each: true })
  emotions?: Emotion[] | null;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  moodIntensity?: number | null;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  wellbeingScore?: number | null;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  stressLevel?: number | null;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  anxietyLevel?: number | null;

  @IsOptional()
  @IsNumber()
  @Min(0)
  @Max(24)
  sleepHours?: number | null;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  sleepQuality?: number | null;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  energyLevel?: number | null;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  fatigueLevel?: number | null;

  @IsOptional()
  @IsArray()
  @ArrayUnique()
  @ArrayMaxSize(20)
  @IsEnum(StressTrigger, { each: true })
  stressTriggers?: StressTrigger[] | null;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  focusLevel?: number | null;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  motivationLevel?: number | null;

  @IsOptional()
  @IsNumber()
  @Min(0)
  waterIntakeLiters?: number | null;

  @IsOptional()
  @IsEnum(ActivityType)
  activityType?: ActivityType | null;

  @IsOptional()
  @IsInt()
  @Min(0)
  activityMinutes?: number | null;

  @IsOptional()
  @IsString()
  @MaxLength(5000)
  journal?: string | null;
}