import { ApiPropertyOptional, PartialType } from '@nestjs/swagger';
import { CreateSexualHealthCheckInDto } from './create-checkin.dto';

/**
 * Every field is optional. Send a field as null to clear it.
 * The user id is never accepted from the request body.
 */
export class UpdateSexualHealthCheckInDto extends PartialType(
  CreateSexualHealthCheckInDto,
) {}
