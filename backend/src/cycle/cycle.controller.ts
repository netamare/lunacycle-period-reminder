import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { CurrentUser } from '../auth/current-user.decorator';
import { SupabaseAuthGuard } from '../auth/supabase-auth.guard';
import { CycleService } from './cycle.service';
import { CreateCycleDto } from './dto/create-cycle.dto';
import { UpdateCycleDto } from './dto/update-cycle.dto';
import { CycleHistoryQueryDto } from './dto/cycle-history-query.dto';

@ApiTags('cycle')
@ApiBearerAuth()
@Controller('api/cycle')
@UseGuards(SupabaseAuthGuard)
export class CycleController {
  constructor(private readonly cycleService: CycleService) {}

  @Post()
  @ApiOperation({ summary: 'Create a menstrual period record' })
  async create(
    @CurrentUser() user: { id: string },
    @Body() dto: CreateCycleDto,
  ) {
    const data = await this.cycleService.create(user.id, dto);
    return {
      success: true,
      message: 'Period record created successfully',
      data,
    };
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Update a menstrual period record' })
  async update(
    @CurrentUser() user: { id: string },
    @Param('id') id: string,
    @Body() dto: UpdateCycleDto,
  ) {
    const data = await this.cycleService.update(user.id, id, dto);
    return {
      success: true,
      message: 'Period record updated successfully',
      data,
    };
  }

  @Delete(':id')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Delete a menstrual period record' })
  async remove(
    @CurrentUser() user: { id: string },
    @Param('id') id: string,
  ) {
    await this.cycleService.delete(user.id, id);
    return {
      success: true,
      message: 'Period record deleted successfully',
      data: null,
    };
  }

  @Get('current')
  @ApiOperation({ summary: 'Get current cycle information' })
  async current(@CurrentUser() user: { id: string }) {
    const data = await this.cycleService.getCurrentCycle(user.id);
    return {
      success: true,
      message: 'Current cycle information retrieved successfully',
      data,
    };
  }

  @Get('history')
  @ApiOperation({ summary: 'Get menstrual period history' })
  async history(
    @CurrentUser() user: { id: string },
    @Query() query: CycleHistoryQueryDto,
  ) {
    const data = await this.cycleService.getHistory(user.id, query);
    return {
      success: true,
      message: 'Period history retrieved successfully',
      data,
    };
  }

  @Get('predictions')
  @ApiOperation({ summary: 'Get cycle predictions' })
  async predictions(@CurrentUser() user: { id: string }) {
    const data = await this.cycleService.getPredictions(user.id);
    return {
      success: true,
      message: 'Cycle predictions retrieved successfully',
      data,
    };
  }
}
