import {
  ValidatorConstraint,
  ValidatorConstraintInterface,
  ValidationArguments,
} from 'class-validator';

const MEANINGFUL_FIELDS = [
  'primaryMood',
  'emotions',
  'moodIntensity',
  'wellbeingScore',
  'stressLevel',
  'anxietyLevel',
  'sleepHours',
  'sleepQuality',
  'energyLevel',
  'fatigueLevel',
  'stressTriggers',
  'focusLevel',
  'motivationLevel',
  'waterIntakeLiters',
  'activityType',
  'activityMinutes',
  'journal',
];

@ValidatorConstraint({ name: 'atLeastOneMeaningfulField', async: false })
export class AtLeastOneMeaningfulFieldConstraint
  implements ValidatorConstraintInterface
{
  validate(_value: unknown, args: ValidationArguments): boolean {
    const object = args.object as Record<string, unknown>;
    return MEANINGFUL_FIELDS.some((field) => {
      const value = object[field];
      if (value === undefined || value === null) return false;
      if (Array.isArray(value)) return value.length > 0;
      if (typeof value === 'string') return value.trim().length > 0;
      return true;
    });
  }

  defaultMessage(): string {
    return 'At least one health or emotional field must be provided';
  }
}