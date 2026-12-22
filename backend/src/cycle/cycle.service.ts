import {
  BadRequestException,
  ConflictException,
  HttpException,
  HttpStatus,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { CycleRepository } from './cycle.repository';
import { PredictionService } from './prediction.service';
import { CreateCycleDto } from './dto/create-cycle.dto';
import { UpdateCycleDto } from './dto/update-cycle.dto';
import { CycleHistoryQueryDto } from './dto/cycle-history-query.dto';
import { CycleRecord } from './interfaces/cycle.interface';
import {
  CurrentCycleInfo,
  CyclePredictions,
} from './interfaces/prediction.interface';

@Injectable()
export class CycleService {
  constructor(
    private readonly repository: CycleRepository,
    private readonly prediction: PredictionService,
  ) {}

  private validateDateRange(startDate: string, endDate?: string | null): void {
    if (endDate && endDate < startDate) {
      throw new BadRequestException('End date cannot be before start date');
    }
  }

  private rangesOverlap(
    aStart: string,
    aEnd: string | null,
    bStart: string,
    bEnd: string | null,
  ): boolean {
    const aEndValue = aEnd ?? '9999-12-31';
    const bEndValue = bEnd ?? '9999-12-31';
    return aStart <= bEndValue && bStart <= aEndValue;
  }

  private async ensureNoOverlap(
    userId: string,
    startDate: string,
    endDate: string | null,
    excludeId?: string,
  ): Promise<void> {
    const existing = await this.repository.findAll(userId);
    for (const record of existing) {
      if (excludeId && record.id === excludeId) {
        continue;
      }
      if (
        this.rangesOverlap(startDate, endDate, record.startDate, record.endDate)
      ) {
        throw new ConflictException('Period record overlaps an existing record');
      }
    }
  }

  private handleDatabaseError(error: unknown): never {
    const code =
      typeof error === 'object' && error !== null && 'code' in error
        ? (error as { code?: string }).code
        : undefined;
    if (code === '23P01' || code === '23505') {
      throw new ConflictException('Period record overlaps an existing record');
    }
    const message =
      typeof error === 'object' && error !== null && 'message' in error
        ? String((error as { message?: unknown }).message)
        : 'Database request failed';
    throw new HttpException(
      code ? `${message} (code: ${code})` : message,
      HttpStatus.INTERNAL_SERVER_ERROR,
    );
  }

  async create(userId: string, dto: CreateCycleDto): Promise<CycleRecord> {
    this.validateDateRange(dto.startDate, dto.endDate ?? null);
    await this.ensureNoOverlap(userId, dto.startDate, dto.endDate ?? null);
    try {
      return await this.repository.create(userId, dto);
    } catch (error) {
      this.handleDatabaseError(error);
    }
  }

  async update(
    userId: string,
    id: string,
    dto: UpdateCycleDto,
  ): Promise<CycleRecord> {
    const existing = await this.repository.findById(userId, id);
    if (!existing) {
      throw new NotFoundException('Cycle record not found');
    }

    const startDate = dto.startDate ?? existing.startDate;
    const endDate =
      dto.endDate === undefined ? existing.endDate : dto.endDate;

    this.validateDateRange(startDate, endDate);
    await this.ensureNoOverlap(userId, startDate, endDate, id);

    try {
      return await this.repository.update(userId, id, {
        startDate,
        endDate,
        flow: dto.flow,
        notes: dto.notes,
      });
    } catch (error) {
      this.handleDatabaseError(error);
    }
  }

  async delete(userId: string, id: string): Promise<void> {
    const existing = await this.repository.findById(userId, id);
    if (!existing) {
      throw new NotFoundException('Cycle record not found');
    }
    await this.repository.delete(userId, id);
  }

  async getCurrentCycle(userId: string): Promise<CurrentCycleInfo> {
    const records = await this.repository.findAll(userId);
    return this.prediction.getCurrentCycleInfo(records);
  }

  async getHistory(
    userId: string,
    query: CycleHistoryQueryDto,
  ): Promise<{ data: CycleRecord[]; total: number; page: number; limit: number }> {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const result = await this.repository.list(
      userId,
      page,
      limit,
      query.startDate,
      query.endDate,
    );
    return { ...result, page, limit };
  }

  async getPredictions(userId: string): Promise<CyclePredictions> {
    const records = await this.repository.findAll(userId);
    return this.prediction.calculatePredictions(records);
  }

  async getCycleHistory(userId: string): Promise<CycleRecord[]> {
    return this.repository.findAll(userId);
  }

  async getCyclePredictions(userId: string): Promise<CyclePredictions> {
    return this.getPredictions(userId);
  }
}
