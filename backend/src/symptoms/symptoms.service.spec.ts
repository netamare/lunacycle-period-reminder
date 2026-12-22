import { NotFoundException } from '@nestjs/common';
import { validate } from 'class-validator';
import { SymptomsService } from './symptoms.service';
import { SymptomsRepository } from './symptoms.repository';
import { CreateSymptomDto } from './dto/create-symptom.dto';
import { UpdateSymptomDto } from './dto/update-symptom.dto';
import { SymptomQueryDto } from './dto/symptom-query.dto';
import { SymptomRecord } from './interfaces/symptom.interface';
import { jest } from '@jest/globals';

describe('SymptomsService', () => {
  let service: SymptomsService;
  let repository: jest.Mocked<SymptomsRepository>;

  const record = (overrides: Partial<SymptomRecord> = {}): SymptomRecord => ({
    id: '1',
    userId: 'user-1',
    name: 'Headache',
    severity: 5,
    durationMinutes: 30,
    bodyLocation: 'Head',
    symptomDate: '2026-12-01',
    notes: null,
    createdAt: '2026-12-01T00:00:00.000Z',
    updatedAt: '2026-12-01T00:00:00.000Z',
    ...overrides,
  });

  beforeEach(() => {
    repository = {
      create: jest.fn(),
      findById: jest.fn(),
      update: jest.fn(),
      delete: jest.fn(),
      findAll: jest.fn(),
      list: jest.fn(),
    } as unknown as jest.Mocked<SymptomsRepository>;
    service = new SymptomsService(repository);
  });

  it('creates a symptom record', async () => {
    const dto: CreateSymptomDto = {
      name: 'Headache',
      severity: 5,
      symptomDate: '2026-12-01',
    };
    const created = record();
    repository.create.mockResolvedValue(created);
    const result = await service.create('user-1', dto);
    expect(result.id).toBe('1');
    expect((repository.create as jest.Mock)).toHaveBeenCalledWith('user-1', dto);
  });

  it('rejects invalid severity via DTO validation', async () => {
    const dto = new CreateSymptomDto();
    dto.name = 'Headache';
    dto.severity = 11;
    dto.symptomDate = '2026-12-01';
    const errors = await validate(dto);
    expect(errors.length).toBeGreaterThan(0);
  });

  it('rejects missing required fields via DTO validation', async () => {
    const dto = new CreateSymptomDto();
    const errors = await validate(dto);
    expect(errors.length).toBeGreaterThan(0);
  });

  it('updates an existing symptom', async () => {
    const existing = record();
    const updated = record({ severity: 8, notes: 'worse' });
    repository.findById.mockResolvedValue(existing);
    repository.update.mockResolvedValue(updated);
    const dto: UpdateSymptomDto = { severity: 8, notes: 'worse' };
    const result = await service.update('user-1', '1', dto);
    expect(result.severity).toBe(8);
    expect((repository.update as jest.Mock)).toHaveBeenCalledWith('user-1', '1', dto);
  });

  it('throws when updating a missing symptom', async () => {
    repository.findById.mockResolvedValue(null);
    await expect(
      service.update('user-1', 'missing', { notes: 'test' }),
    ).rejects.toBeInstanceOf(NotFoundException);
  });

  it('deletes an existing symptom', async () => {
    const existing = record();
    repository.findById.mockResolvedValue(existing);
    repository.delete.mockResolvedValue(undefined);
    await service.delete('user-1', '1');
    expect((repository.delete as jest.Mock)).toHaveBeenCalledWith('user-1', '1');
  });

  it('throws when deleting another user symptom', async () => {
    repository.findById.mockResolvedValue(null);
    await expect(service.delete('user-2', '1')).rejects.toBeInstanceOf(
      NotFoundException,
    );
  });

  it('returns paginated and filtered symptoms', async () => {
    const records = [record(), record({ id: '2', name: 'Cramps' })];
    repository.list.mockResolvedValue({ data: records, total: 2 });
    const query = new SymptomQueryDto();
    query.page = 1;
    query.limit = 10;
    query.name = 'Head';
    const result = await service.getSymptoms('user-1', query);
    expect(result.data.length).toBe(2);
    expect(result.total).toBe(2);
    expect(result.page).toBe(1);
    expect(result.limit).toBe(10);
    expect((repository.list as jest.Mock)).toHaveBeenCalled();
  });

  it('groups history by date', async () => {
    const r1 = record({ id: '1', symptomDate: '2026-12-01' });
    const r2 = record({ id: '2', symptomDate: '2026-12-02' });
    const r3 = record({ id: '3', symptomDate: '2026-12-01' });
    repository.findAll.mockResolvedValue([r1, r2, r3]);
    const query = new SymptomQueryDto();
    const groups = await service.getHistory('user-1', query);
    expect(groups.length).toBe(2);
    expect(groups[0].date).toBe('2026-12-02');
    expect(groups[1].symptoms.length).toBe(2);
  });

  it('calculates summary', async () => {
    const records = [
      record({ name: 'Headache', severity: 5 }),
      record({ id: '2', name: 'Headache', severity: 7 }),
      record({ id: '3', name: 'Cramps', severity: 3 }),
    ];
    repository.findAll.mockResolvedValue(records);
    const query = new SymptomQueryDto();
    const summary = await service.getSummary('user-1', query);
    expect(summary.totalRecords).toBe(3);
    expect(summary.averageSeverity).toBe(5);
    expect(summary.mostFrequentSymptom).toBe('Headache');
    expect(summary.severeCount).toBe(1);
    expect(summary.frequencyByName['Headache']).toBe(2);
    expect(summary.averageSeverityByName['Headache']).toBe(6);
  });

  it('handles empty summary', async () => {
    repository.findAll.mockResolvedValue([]);
    const query = new SymptomQueryDto();
    const summary = await service.getSummary('user-1', query);
    expect(summary.totalRecords).toBe(0);
    expect(summary.averageSeverity).toBeNull();
    expect(summary.mostFrequentSymptom).toBeNull();
    expect(summary.severeCount).toBe(0);
    expect(summary.frequencyByName).toEqual({});
    expect(summary.averageSeverityByName).toEqual({});
  });

  it('returns empty history for empty results', async () => {
    repository.findAll.mockResolvedValue([]);
    const query = new SymptomQueryDto();
    const groups = await service.getHistory('user-1', query);
    expect(groups).toEqual([]);
  });
});
