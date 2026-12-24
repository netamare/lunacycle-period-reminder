import {
  BadRequestException,
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOperation,
  ApiQuery,
  ApiResponse,
  ApiTags,
} from '@nestjs/swagger';
import { CurrentUser } from '../auth/current-user.decorator';
import { SupabaseAuthGuard } from '../auth/supabase-auth.guard';
import { SexualHealthService } from './sexual-health.service';
import { SexualHealthContextService } from './sexual-health-context.service';
import { SexualHealthQuestioningService } from './sexual-health-questioning.service';
import { SexualConcern } from './enums/sexual-concern.enum';
import { CreateSexualHealthCheckInDto } from './dto/create-checkin.dto';
import { UpdateSexualHealthCheckInDto } from './dto/update-checkin.dto';
import { SexualHealthQueryDto } from './dto/checkin-query.dto';
import { UpdateSexualHealthPreferencesDto } from './dto/preferences.dto';

@ApiTags('sexual-health')
@ApiBearerAuth()
@ApiResponse({ status: 401, description: 'Authentication required' })
@ApiResponse({ status: 404, description: 'Check-in not found for this user' })
@Controller('api/sexual-health')
@UseGuards(SupabaseAuthGuard)
export class SexualHealthController {
  constructor(
    private readonly service: SexualHealthService,
    private readonly contextService: SexualHealthContextService,
    private readonly questioningService: SexualHealthQuestioningService,
  ) {}

  @Post('check-ins')
  @ApiOperation({
    summary: 'Create a sexual health check-in',
    description:
      'All sensitive fields are optional. Multiple check-ins are allowed on the same date. The user id comes from the access token only.',
  })
  @ApiResponse({ status: 201, description: 'Check-in created' })
  @ApiResponse({ status: 400, description: 'Validation failed' })
  async create(
    @CurrentUser() user: { id: string },
    @Body() dto: CreateSexualHealthCheckInDto,
  ) {
    const data = await this.service.create(user.id, dto);
    return { message: 'Sexual health check-in created successfully', data };
  }

  @Get('check-ins/today')
  @ApiOperation({ summary: "Get today's sexual health check-ins" })
  @ApiQuery({ name: 'timezone', required: false, type: String })
  async today(
    @CurrentUser() user: { id: string },
    @Query() query: SexualHealthQueryDto,
  ) {
    return this.service.getToday(user.id, query.timezone);
  }

  @Get('check-ins/history')
  @ApiOperation({
    summary: 'Get check-in history',
    description: 'Newest first. Supports date filters. Multiple entries per date are returned.',
  })
  async history(
    @CurrentUser() user: { id: string },
    @Query() query: SexualHealthQueryDto,
  ) {
    const data = await this.service.getHistory(user.id, query);
    return { data };
  }

  @Get('check-ins/summary')
  @ApiOperation({
    summary: 'Get summary numbers',
    description:
      'Missing values are ignored in averages. A value is null when there is not enough data. Sample sizes are returned.',
  })
  async summary(
    @CurrentUser() user: { id: string },
    @Query() query: SexualHealthQueryDto,
  ) {
    return this.service.getSummary(user.id, query);
  }

  @Get('check-ins/patterns')
  @ApiOperation({
    summary: 'Get patterns',
    description:
      'Reports observations only. Estimated cycle phases are not confirmed ovulation. No causation is claimed.',
  })
  async patterns(
    @CurrentUser() user: { id: string },
    @Query() query: SexualHealthQueryDto,
  ) {
    return this.service.getPatterns(user.id, query);
  }

  @Get('check-ins')
  @ApiOperation({
    summary: 'List check-ins',
    description: 'Newest first with pagination (page, limit) and date filters.',
  })
  async list(
    @CurrentUser() user: { id: string },
    @Query() query: SexualHealthQueryDto,
  ) {
    return this.service.getCheckIns(user.id, query);
  }

  @Get('check-ins/:id')
  @ApiOperation({ summary: 'Get one check-in by id' })
  async getOne(
    @CurrentUser() user: { id: string },
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    const data = await this.service.findById(user.id, id);
    return { data };
  }

  @Patch('check-ins/:id')
  @ApiOperation({
    summary: 'Update a check-in',
    description: 'Supports partial updates. Send null to clear an optional field.',
  })
  async update(
    @CurrentUser() user: { id: string },
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateSexualHealthCheckInDto,
  ) {
    const data = await this.service.update(user.id, id, dto);
    return { message: 'Sexual health check-in updated successfully', data };
  }

  @Delete('check-ins/:id')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Delete a check-in' })
  async remove(
    @CurrentUser() user: { id: string },
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    await this.service.delete(user.id, id);
    return { message: 'Sexual health check-in deleted successfully' };
  }

  @Get('preferences')
  @ApiOperation({ summary: 'Get sexual health preferences' })
  async getPreferences(@CurrentUser() user: { id: string }) {
    const data = await this.service.getPreferences(user.id);
    return { data };
  }

  @Patch('preferences')
  @ApiOperation({
    summary: 'Update sexual health preferences',
    description:
      'Controls AI personalization and AI consent. Personalization is off by default and can be revoked at any time.',
  })
  async updatePreferences(
    @CurrentUser() user: { id: string },
    @Body() dto: UpdateSexualHealthPreferencesDto,
  ) {
    const data = await this.service.updatePreferences(user.id, dto);
    return { message: 'Preferences updated successfully', data };
  }

  @Get('assistant/next-question')
  @ApiOperation({
    summary: 'Get the next sexual health question for one concern',
    description:
      'Returns one question at a time. Urgent symptoms or safety concerns stop routine questions and return a message instead.',
  })
  @ApiQuery({ name: 'concern', required: true, enum: SexualConcern })
  @ApiQuery({ name: 'days', required: false, type: Number })
  @ApiQuery({ name: 'skipFields', required: false, type: String })
  async nextQuestion(
    @CurrentUser() user: { id: string },
    @Query('concern') concern: string,
    @Query('days') days?: string,
    @Query('skipFields') skipFields?: string,
  ) {
    if (!Object.values(SexualConcern).includes(concern as SexualConcern)) {
      throw new BadRequestException('Invalid sexual health concern');
    }
    const skip =
      skipFields === undefined || skipFields === null || skipFields.trim() === ''
        ? undefined
        : skipFields
            .split(',')
            .map((value) => value.trim())
            .filter((value) => value.length > 0);
    const parsedDays =
      days === undefined || days === null || days.trim() === ''
        ? undefined
        : Number(days);
    const data = await this.questioningService.getNextQuestion(
      user.id,
      concern as SexualConcern,
      { days: parsedDays, skipFields: skip },
    );
    return { data };
  }

  @Get('assistant/context')
  @ApiOperation({
    summary: 'Get sexual health context for the assistant',
    description:
      'Returns structured context only when the user enabled AI personalization. Private notes stay out unless opted in.',
  })
  @ApiQuery({ name: 'days', required: false, type: Number })
  async context(
    @CurrentUser() user: { id: string },
    @Query('days') days?: string,
  ) {
    const parsedDays =
      days === undefined || days === null || days.trim() === ''
        ? undefined
        : Number(days);
    const data = await this.contextService.getSexualHealthContext(user.id, {
      days: parsedDays,
    });
    return { data };
  }
}
