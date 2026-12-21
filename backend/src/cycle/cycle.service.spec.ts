import { ConflictException, NotFoundException } from '@nestjs/common';
import { CycleService } from './cycle.service';
import { CycleRepository } from './cycle.repository';
import { PredictionService } from './prediction.service';
import { CycleRecord } from './interfaces/cycle.interface';
import { jest } from '@jest/globals';
import { Flow } from './dto/create-cycle.dto';

describe('CycleService', () => {
  let service: CycleService;
  let repository: jest.Mocked<CycleRepository>;

  beforeEach(() => {
    repository = {
      create: jest.fn(),
      findById: jest.fn(),
      update: jest.fn(),
      delete: jest.fn(),
      findAll: jest.fn(),
      list: jest.fn(),
    } as unknown as jest.Mocked<CycleRepository>;
    const prediction = new PredictionService();
    service = new CycleService(repository, prediction);
  });

  it('creates a valid period', async () => {
    const dto = {
      startDate: '2026-12-01',
      endDate: '2026-12-05',
      flow: Flow.MEDIUM,
    };
    const record: CycleRecord = {
      id: '1',
      userId: 'user-1',
      startDate: dto.startDate,
      endDate: dto.endDate,
      flow: dto.flow,
      createdAt: dto.startDate,
      updatedAt: dto.startDate,
    };
    repository.findAll.mockResolvedValue([]);
    repository.create.mockResolvedValue(record);

    const result = await service.create('user-1', dto);
    expect(result.id).toBe('1');
  });

  it('rejects overlapping periods', async () => {
    const existing: CycleRecord = {
      id: '1',
      userId: 'user-1',
      startDate: '2026-12-01',
      endDate: '2026-12-05',
      flow: 'medium',
      createdAt: '2026-12-01',
      updatedAt: '2026-12-01',
    };
    repository.findAll.mockResolvedValue([existing]);

    await expect(
      service.create('user-1', {
        startDate: '2026-12-03',
        endDate: '2026-12-07',
        flow: Flow.LIGHT,
      }),
    ).rejects.toBeInstanceOf(ConflictException);
  });

  it('throws when updating a missing record', async () => {
    repository.findById.mockResolvedValue(null);
    await expect(
      service.update('user-1', 'missing', { notes: 'test' }),
    ).rejects.toBeInstanceOf(NotFoundException);
  });

  it('deletes an existing record', async () => {
    const existing: CycleRecord = {
      id: '1',
      userId: 'user-1',
      startDate: '2026-12-01',
      endDate: '2026-12-05',
      flow: 'medium',
      createdAt: '2026-12-01',
      updatedAt: '2026-12-01',
    };
    repository.findById.mockResolvedValue(existing);
    repository.delete.mockResolvedValue(undefined);

    await service.delete('user-1', '1');
    expect((repository.delete as jest.Mock)).toHaveBeenCalledWith('user-1', '1');
  });
});
