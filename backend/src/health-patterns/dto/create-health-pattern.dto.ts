import { Type } from 'class-transformer';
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
  Validate,
} from 'class-validator';
import { Mood } from '../enums/mood.enum';
import { Emotion } from '../enums/emotion.enum';
import { StressTrigger } from '../enums/stress-trigger.enum';
import { ActivityType } from '../enums/activity-type.enum';
import { AtLeastOneMeaningfulFieldConstraint } from '../validators/at-least-one-field.validator';

export class CreateHealthPatternDto {
  @IsDateString()
  @Validate(AtLeastOneMeaningfulFieldConstraint)
  date!: string;

  @IsOptional()
  @IsEnum(Mood)
  primaryMood?: Mood;

  @IsOptional()
  @IsArray()
  @ArrayUnique()
  @ArrayMaxSize(20)
  @IsEnum(Emotion, { each: true })
  emotions?: Emotion[];

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  moodIntensity?: number;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  wellbeingScore?: number;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  stressLevel?: number;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  anxietyLevel?: number;

  @IsOptional()
  @IsNumber()
  @Min(0)
  @Max(24)
  sleepHours?: number;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  sleepQuality?: number;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  energyLevel?: number;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  fatigueLevel?: number;

  @IsOptional()
  @IsArray()
  @ArrayUnique()
  @ArrayMaxSize(20)
  @IsEnum(StressTrigger, { each: true })
  stressTriggers?: StressTrigger[];

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  focusLevel?: number;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  motivationLevel?: number;

  @IsOptional()
  @IsNumber()
  @Min(0)
  waterIntakeLiters?: number;

  @IsOptional()
  @IsEnum(ActivityType)
  activityType?: ActivityType;

  @IsOptional()
  @IsInt()
  @Min(0)
  activityMinutes?: number;

  @IsOptional()
  @IsString()
  @MaxLength(5000)
  journal?: string;
}