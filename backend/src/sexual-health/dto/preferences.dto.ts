import { ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsBoolean,
  IsEnum,
  IsInt,
  IsOptional,
  Max,
  Min,
} from 'class-validator';
import { PregnancyIntention } from '../enums/pregnancy-intention.enum';

export class UpdateSexualHealthPreferencesDto {
  @ApiPropertyOptional({ enum: PregnancyIntention })
  @IsOptional()
  @IsEnum(PregnancyIntention)
  pregnancyIntention?: PregnancyIntention | null;

  @ApiPropertyOptional({
    example: false,
    description:
      'Allow the assistant to use sexual health data for personalization',
  })
  @IsOptional()
  @IsBoolean()
  aiPersonalizationEnabled?: boolean;

  @ApiPropertyOptional({ example: 30, minimum: 1, maximum: 365 })
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(365)
  aiContextWindowDays?: number;

  @ApiPropertyOptional({
    example: false,
    description: 'Include private notes in AI context (off by default)',
  })
  @IsOptional()
  @IsBoolean()
  aiIncludePrivateNotes?: boolean;

  @ApiPropertyOptional({ example: false })
  @IsOptional()
  @IsBoolean()
  screeningRemindersEnabled?: boolean;
}
