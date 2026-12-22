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
import { SymptomsService } from './symptoms.service';
import { CreateSymptomDto } from './dto/create-symptom.dto';
import { UpdateSymptomDto } from './dto/update-symptom.dto';
import { SymptomQueryDto } from './dto/symptom-query.dto';

@ApiTags('symptoms')
@ApiBearerAuth()
@Controller('api/symptoms')
@UseGuards(SupabaseAuthGuard)
export class SymptomsController {
  constructor(private readonly symptomsService: SymptomsService) {}

  @Post()
  @ApiOperation({ summary: 'Create a symptom record' })
  async create(
    @CurrentUser() user: { id: string },
    @Body() dto: CreateSymptomDto,
  ) {
    const data = await this.symptomsService.create(user.id, dto);
    return { success: true, message: 'Symptom record created successfully', data };
  }

  @Get('history')
  @ApiOperation({ summary: 'Get symptom records grouped by date' })
  @ApiQuery({ name: 'startDate', required: false, type: String })
  @ApiQuery({ name: 'endDate', required: false, type: String })
  async history(
    @CurrentUser() user: { id: string },
    @Query() query: SymptomQueryDto,
  ) {
    const data = await this.symptomsService.getHistory(user.id, query);
    return { success: true, message: 'Symptom history retrieved successfully', data };
  }

  @Get('summary')
  @ApiOperation({ summary: 'Get symptom summary statistics' })
  @ApiQuery({ name: 'startDate', required: false, type: String })
  @ApiQuery({ name: 'endDate', required: false, type: String })
  async summary(
    @CurrentUser() user: { id: string },
    @Query() query: SymptomQueryDto,
  ) {
    const data = await this.symptomsService.getSummary(user.id, query);
    return { success: true, message: 'Symptom summary retrieved successfully', data };
  }

  @Get()
  @ApiOperation({ summary: 'Get symptom records with pagination and filters' })
  @ApiQuery({ name: 'page', required: false, type: Number })
  @ApiQuery({ name: 'limit', required: false, type: Number })
  @ApiQuery({ name: 'name', required: false, type: String })
  @ApiQuery({ name: 'startDate', required: false, type: String })
  @ApiQuery({ name: 'endDate', required: false, type: String })
  async list(
    @CurrentUser() user: { id: string },
    @Query() query: SymptomQueryDto,
  ) {
    const data = await this.symptomsService.getSymptoms(user.id, query);
    return { success: true, message: 'Symptoms retrieved successfully', data };
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Update a symptom record' })
  async update(
    @CurrentUser() user: { id: string },
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateSymptomDto,
  ) {
    const data = await this.symptomsService.update(user.id, id, dto);
    return { success: true, message: 'Symptom record updated successfully', data };
  }

  @Delete(':id')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Delete a symptom record' })
  async remove(
    @CurrentUser() user: { id: string },
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    await this.symptomsService.delete(user.id, id);
    return { success: true, message: 'Symptom record deleted successfully', data: null };
  }
}
