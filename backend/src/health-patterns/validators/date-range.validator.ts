import {
  ValidatorConstraint,
  ValidatorConstraintInterface,
  ValidationArguments,
} from 'class-validator';

@ValidatorConstraint({ name: 'validDateRange', async: false })
export class ValidDateRangeConstraint implements ValidatorConstraintInterface {
  validate(_value: unknown, args: ValidationArguments): boolean {
    const object = args.object as { startDate?: string; endDate?: string };
    if (!object.startDate || !object.endDate) return true;
    return object.startDate <= object.endDate;
  }

  defaultMessage(): string {
    return 'startDate must be before or equal to endDate';
  }
}