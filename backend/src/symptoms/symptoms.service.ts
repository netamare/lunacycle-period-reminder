import {
  HttpException,
  HttpStatus,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { SymptomsRepository } from './symptoms.repository';
import { CreateSymptomDto } from './dto/create-symptom.dto';
import { UpdateSymptomDto } from './dto/update-symptom.dto';
import { SymptomQueryDto } from './dto/symptom-query.dto';
import {
  SymptomRecord,
  SymptomFilters,
  SymptomHistoryGroup,
  SymptomSummary,
} from './interfaces/symptom.interface';

@Injectable()
export class SymptomsService {
  constructor(private readonly repository: SymptomsRepository) {}

  private toFilters(query?: Partial<SymptomQueryDto>): SymptomFilters {
    return {
      name: query?.name,
      startDate: query?.startDate,
      endDate: query?.endDate,
    };
  }

  private handleDatabaseError(error: unknown): never {
    const code =
      typeof error === 'object' && error !== null && 'code' in error
        ? (error as { code?: string }).code
        : undefined;
    const message =
      typeof error === 'object' && error !== null && 'message' in error
        ? String((error as { message?: unknown }).message)
        : 'Database request failed';
    throw new HttpException(
      code ? `${message} (code: ${code})` : message,
      HttpStatus.INTERNAL_SERVER_ERROR,
    );
  }

  async create(userId: string, dto: CreateSymptomDto): Promise<SymptomRecord> {
    try {
      return await this.repository.create(userId, dto);
    } catch (error) {
      this.handleDatabaseError(error);
    }
  }

  async update(
    userId: string,
    id: string,
    dto: UpdateSymptomDto,
  ): Promise<SymptomRecord> {
    const existing = await this.repository.findById(userId, id);
    if (!existing) {
      throw new NotFoundException('Symptom record not found');
    }
    try {
      return await this.repository.update(userId, id, dto);
    } catch (error) {
      this.handleDatabaseError(error);
    }
  }

  async delete(userId: string, id: string): Promise<void> {
    const existing = await this.repository.findById(userId, id);
    if (!existing) {
      throw new NotFoundException('Symptom record not found');
    }
    await this.repository.delete(userId, id);
  }

  async getSymptoms(userId: string, query: SymptomQueryDto) {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const filters = this.toFilters(query);
    const result = await this.repository.list(userId, page, limit, filters);
    return { data: result.data, total: result.total, page, limit };
  }

  async getHistory(
    userId: string,
    query: SymptomQueryDto,
  ): Promise<SymptomHistoryGroup[]> {
    const filters = this.toFilters(query);
    const records = await this.repository.findAll(userId, filters);
    const groups = new Map<string, SymptomRecord[]>();
    for (const record of records) {
      const list = groups.get(record.symptomDate) ?? [];
      list.push(record);
      groups.set(record.symptomDate, list);
    }
    return Array.from(groups.entries())
      .sort(([a], [b]) => (a < b ? 1 : -1))
      .map(([date, symptoms]) => ({
        date,
        symptoms: symptoms.sort((a, b) =>
          a.createdAt < b.createdAt ? 1 : -1,
        ),
      }));
  }

  async getSummary(
    userId: string,
    query: SymptomQueryDto,
  ): Promise<SymptomSummary> {
    const filters = this.toFilters(query);
    const records = await this.repository.findAll(userId, filters);

    const frequencyByName: Record<string, number> = {};
    const severitySumByName: Record<string, number> = {};
    let totalSeverity = 0;
    let severeCount = 0;

    for (const record of records) {
      frequencyByName[record.name] = (frequencyByName[record.name] ?? 0) + 1;
      severitySumByName[record.name] =
        (severitySumByName[record.name] ?? 0) + record.severity;
      totalSeverity += record.severity;
      if (record.severity >= 7) severeCount += 1;
    }

    const averageSeverityByName: Record<string, number> = {};
    for (const name of Object.keys(frequencyByName)) {
      averageSeverityByName[name] =
        severitySumByName[name] / frequencyByName[name];
    }

    let mostFrequentSymptom: string | null = null;
    let maxCount = 0;
    for (const [name, count] of Object.entries(frequencyByName)) {
      if (count > maxCount) {
        maxCount = count;
        mostFrequentSymptom = name;
      }
    }

    return {
      totalRecords: records.length,
      averageSeverity:
        records.length > 0 ? totalSeverity / records.length : null,
      mostFrequentSymptom,
      severeCount,
      frequencyByName,
      averageSeverityByName,
    };
  }

  // AI integration hooks
  async getRecentSymptoms(
    userId: string,
    limit = 10,
  ): Promise<SymptomRecord[]> {
    const result = await this.repository.list(userId, 1, limit, {});
    return result.data;
  }

  async getSymptomSummary(
    userId: string,
    query?: SymptomQueryDto,
  ): Promise<SymptomSummary> {
    return this.getSummary(userId, query ?? new SymptomQueryDto());
  }
}
