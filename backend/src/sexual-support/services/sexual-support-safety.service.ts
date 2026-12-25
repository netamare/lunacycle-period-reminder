import { Injectable } from '@nestjs/common';

const URGENT_KEYWORDS = [
  'severe pain',
  'heavy bleeding',
  'faint',
  'fainting',
  'coercion',
  'assault',
  'rape',
  'bleeding heavily',
];

@Injectable()
export class SexualSupportSafetyService {
  isUrgent(message: string, context?: { painSeverity?: number | null; safetyConcern?: boolean | null }): boolean {
    const text = message.toLowerCase();
    if (URGENT_KEYWORDS.some((keyword) => text.includes(keyword))) return true;
    if (context?.painSeverity !== null && context?.painSeverity !== undefined && context.painSeverity >= 8) return true;
    if (context?.safetyConcern === true) return true;
    return false;
  }

  urgentMessage(): string {
    return 'Your symptoms or situation could need urgent care. Please contact a healthcare professional or emergency services now. This assistant cannot diagnose you.';
  }
}
