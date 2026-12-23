import {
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
  ApiTags,
} from '@nestjs/swagger';
import { CurrentUser } from '../auth/current-user.decorator';
import { SupabaseAuthGuard } from '../auth/supabase-auth.guard';
import { HealthPatternsService } from './health-patterns.service';
import { CreateHealthPatternDto } from './dto/create-health-pattern.dto';
import { UpdateHealthPatternDto } from './dto/update-health-pattern.dto';
import { HealthPatternQueryDto } from './dto/health-pattern-query.dto';
import { HealthPatternTrendsDto } from './dto/health-pattern-trends.dto';

@ApiTags('health-patterns')
@ApiBearerAuth()
@Controller('api/health-patterns')
@UseGuards(SupabaseAuthGuard)
export class HealthPatternsController {
  constructor(private readonly service: HealthPatternsService) {}

  @Post()
  @ApiOperation({ summary: 'Create a daily health check-in' })
  async create(
    @CurrentUser() user: { id: string },
    @Body() dto: CreateHealthPatternDto,
  ) {
    const data = await this.service.create(user.id, dto);
    return { message: 'Health check-in created successfully', data };
  }

  @Get('today')
  @ApiOperation({ summary: "Get today's health check-in" })
  @ApiQuery({ name: 'timezone', required: false, type: String })
  async today(
    @CurrentUser() user: { id: string },
    @Query() query: HealthPatternQueryDto,
  ) {
    return this.service.getToday(user.id, query.timezone);
  }

  @Get('history')
  @ApiOperation({ summary: 'Get health check-in history' })
  async history(
    @CurrentUser() user: { id: string },
    @Query() query: HealthPatternQueryDto,
  ) {
    const data = await this.service.getHistory(user.id, query);
    return { data };
  }

  @Get('summary')
  @ApiOperation({ summary: 'Get health and emotional summary' })
  async summary(
    @CurrentUser() user: { id: string },
    @Query() query: HealthPatternQueryDto,
  ) {
    return this.service.getSummary(user.id, query);
  }

  @Get('trends')
  @ApiOperation({ summary: 'Get health and emotional trends' })
  async trends(
    @CurrentUser() user: { id: string },
    @Query() query: HealthPatternTrendsDto,
  ) {
    const result = await this.service.getTrends(user.id, query);
    return { period: result.period, data: result.data };
  }

  @Get('cycle-patterns')
  @ApiOperation({ summary: 'Get menstrual cycle emotional patterns' })
  async cyclePatterns(
    @CurrentUser() user: { id: string },
    @Query() query: HealthPatternQueryDto,
  ) {
    return this.service.getCyclePatterns(user.id, query);
  }

  @Get()
  @ApiOperation({ summary: 'Get health check-ins with pagination and filters' })
  async list(
    @CurrentUser() user: { id: string },
    @Query() query: HealthPatternQueryDto,
  ) {
    const result = await this.service.getHealthPatterns(user.id, query);
    return { data: result.data, pagination: result.pagination };
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get a health check-in by id' })
  async getOne(
    @CurrentUser() user: { id: string },
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    const data = await this.service.findById(user.id, id);
    if (!data) {
      return { data: null };
    }
    return { data };
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Update a health check-in' })
  async update(
    @CurrentUser() user: { id: string },
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateHealthPatternDto,
  ) {
    const data = await this.service.update(user.id, id, dto);
    return { message: 'Health check-in updated successfully', data };
  }

  @Delete(':id')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Delete a health check-in' })
  async remove(
    @CurrentUser() user: { id: string },
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    await this.service.delete(user.id, id);
    return { message: 'Health check-in deleted successfully' };
  }
}