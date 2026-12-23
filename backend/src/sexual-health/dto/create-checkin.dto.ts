import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  ArrayMaxSize,
  ArrayUnique,
  IsArray,
  IsBoolean,
  IsDateString,
  IsEnum,
  IsInt,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import { ContraceptionMethod } from '../enums/contraception-method.enum';
import { SexualHealthSymptom } from '../enums/sexual-symptom.enum';
import { ConsentStatus } from '../enums/consent-status.enum';
import { PregnancyIntention } from '../enums/pregnancy-intention.enum';
import { PregnancyTestStatus } from '../enums/pregnancy-test-status.enum';
import { ComfortEmotion } from '../enums/comfort-emotion.enum';
import { PainLocation } from '../enums/pain-location.enum';
import { PainTiming } from '../enums/pain-timing.enum';
import { DesireChange } from '../enums/desire-change.enum';

export class CreateSexualHealthCheckInDto {
  @ApiProperty({ example: '2026-12-23', description: 'Check-in date (YYYY-MM-DD)' })
  @IsDateString()
  date!: string;

  @ApiPropertyOptional({ example: true })
  @IsOptional()
  @IsBoolean()
  activityOccurred?: boolean;

  @ApiPropertyOptional({ example: true })
  @IsOptional()
  @IsBoolean()
  protectionUsed?: boolean;

  @ApiPropertyOptional({ enum: ContraceptionMethod, isArray: true })
  @IsOptional()
  @IsArray()
  @ArrayUnique()
  @ArrayMaxSize(10)
  @IsEnum(ContraceptionMethod, { each: true })
  protectionMethods?: ContraceptionMethod[];

  @ApiPropertyOptional({ enum: ContraceptionMethod, isArray: true })
  @IsOptional()
  @IsArray()
  @ArrayUnique()
  @ArrayMaxSize(10)
  @IsEnum(ContraceptionMethod, { each: true })
  contraceptionMethods?: ContraceptionMethod[];

  @ApiPropertyOptional({ example: false })
  @IsOptional()
  @IsBoolean()
  missedDoses?: boolean;

  @ApiPropertyOptional({ example: false })
  @IsOptional()
  @IsBoolean()
  protectionFailure?: boolean;

  @ApiPropertyOptional({ example: false })
  @IsOptional()
  @IsBoolean()
  emergencyContraceptionUsed?: boolean;

  @ApiPropertyOptional({ example: false })
  @IsOptional()
  @IsBoolean()
  pregnancyConcern?: boolean;

  @ApiPropertyOptional({ example: false })
  @IsOptional()
  @IsBoolean()
  possibleSpermExposure?: boolean;

  @ApiPropertyOptional({ enum: PregnancyTestStatus })
  @IsOptional()
  @IsEnum(PregnancyTestStatus)
  pregnancyTestStatus?: PregnancyTestStatus;

  @ApiPropertyOptional({ enum: PregnancyIntention })
  @IsOptional()
  @IsEnum(PregnancyIntention)
  pregnancyIntention?: PregnancyIntention;

  @ApiPropertyOptional({ example: false })
  @IsOptional()
  @IsBoolean()
  painExperienced?: boolean;

  @ApiPropertyOptional({ example: 4, minimum: 1, maximum: 10 })
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  painSeverity?: number;

  @ApiPropertyOptional({ enum: PainLocation })
  @IsOptional()
  @IsEnum(PainLocation)
  painLocation?: PainLocation;

  @ApiPropertyOptional({ enum: PainTiming })
  @IsOptional()
  @IsEnum(PainTiming)
  painTiming?: PainTiming;

  @ApiPropertyOptional({ example: 30, minimum: 0 })
  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(10080)
  painDurationMinutes?: number;

  @ApiPropertyOptional({ example: false })
  @IsOptional()
  @IsBoolean()
  bleedingAfterActivity?: boolean;

  @ApiPropertyOptional({ example: false })
  @IsOptional()
  @IsBoolean()
  recurringDiscomfort?: boolean;

  @ApiPropertyOptional({ enum: SexualHealthSymptom, isArray: true })
  @IsOptional()
  @IsArray()
  @ArrayUnique()
  @ArrayMaxSize(10)
  @IsEnum(SexualHealthSymptom, { each: true })
  symptoms?: SexualHealthSymptom[];

  @ApiPropertyOptional({ example: '2026-12-20' })
  @IsOptional()
  @IsDateString()
  symptomOnsetDate?: string;

  @ApiPropertyOptional({ example: 3, minimum: 1, maximum: 10 })
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  symptomSeverity?: number;

  @ApiPropertyOptional({ example: 2, minimum: 0 })
  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(3650)
  symptomDurationDays?: number;

  @ApiPropertyOptional({ example: 6, minimum: 1, maximum: 10 })
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  desireLevel?: number;

  @ApiPropertyOptional({ enum: DesireChange })
  @IsOptional()
  @IsEnum(DesireChange)
  desireChange?: DesireChange;

  @ApiPropertyOptional({ example: false })
  @IsOptional()
  @IsBoolean()
  desireConcerns?: boolean;

  @ApiPropertyOptional({ type: [String], example: ['stress', 'sleep'] })
  @IsOptional()
  @IsArray()
  @ArrayUnique()
  @ArrayMaxSize(10)
  @IsString({ each: true })
  @MaxLength(100, { each: true })
  desireFactors?: string[];

  @ApiPropertyOptional({ example: 7, minimum: 1, maximum: 10 })
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  emotionalComfort?: number;

  @ApiPropertyOptional({ enum: ComfortEmotion, isArray: true })
  @IsOptional()
  @IsArray()
  @ArrayUnique()
  @ArrayMaxSize(10)
  @IsEnum(ComfortEmotion, { each: true })
  emotions?: ComfortEmotion[];

  @ApiPropertyOptional({ example: 2, minimum: 1, maximum: 10 })
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10)
  anxietyLevel?: number;

  @ApiPropertyOptional({ example: true })
  @IsOptional()
  @IsBoolean()
  feltSafe?: boolean;

  @ApiPropertyOptional({ example: false })
  @IsOptional()
  @IsBoolean()
  relationshipConcerns?: boolean;

  @ApiPropertyOptional({ enum: ConsentStatus })
  @IsOptional()
  @IsEnum(ConsentStatus)
  consentStatus?: ConsentStatus;

  @ApiPropertyOptional({ example: false })
  @IsOptional()
  @IsBoolean()
  safetyConcern?: boolean;

  @ApiPropertyOptional({ maxLength: 2000, description: 'Optional safety notes (private, never sent to AI by default)' })
  @IsOptional()
  @IsString()
  @MaxLength(2000)
  safetyNotes?: string;

  @ApiPropertyOptional({ example: '2026-06-01' })
  @IsOptional()
  @IsDateString()
  lastScreeningDate?: string;

  @ApiPropertyOptional({ example: false })
  @IsOptional()
  @IsBoolean()
  screeningConcerns?: boolean;

  @ApiPropertyOptional({ example: false })
  @IsOptional()
  @IsBoolean()
  interestedInTestingInfo?: boolean;

  @ApiPropertyOptional({ maxLength: 5000, description: 'Private notes (excluded from AI context by default)' })
  @IsOptional()
  @IsString()
  @MaxLength(5000)
  privateNotes?: string;
}
