import { Injectable } from '@nestjs/common';
import { SexualSupportIntent } from '../enums/sexual-support-intent.enum';

@Injectable()
export class SexualSupportIntentService {
  detect(message: string): SexualSupportIntent {
    const text = message.toLowerCase();
    if (text.includes('pregnan')) return SexualSupportIntent.PREGNANCY_CONCERN;
    if (text.includes('contracep') || text.includes('birth control')) return SexualSupportIntent.CONTRACEPTION_SUPPORT;
    if (text.includes('sti') || text.includes('std') || text.includes('infection') || text.includes('testing')) return SexualSupportIntent.STI_AWARENESS;
    if (text.includes('pain') || text.includes('discomfort') || text.includes('dryness') || text.includes('burn')) return SexualSupportIntent.SEXUAL_COMFORT;
    if (text.includes('libido') || text.includes('desire') || text.includes('sex drive')) return SexualSupportIntent.LIBIDO_SUPPORT;
    if (text.includes('history') || text.includes('record') || text.includes('past')) return SexualSupportIntent.SEXUAL_ACTIVITY_HISTORY;
    if (text.includes('pattern')) return SexualSupportIntent.SEXUAL_HEALTH_PATTERNS;
    if (text.includes('cycle') || text.includes('period')) return SexualSupportIntent.CYCLE_SEXUAL_HEALTH;
    if (text.includes('emotional') || text.includes('intimacy') || text.includes('relationship') || text.includes('consent')) return SexualSupportIntent.EMOTIONAL_INTIMACY;
    if (text.includes('satisfaction') || text.includes('wellness')) return SexualSupportIntent.SEXUAL_SATISFACTION;
    if (text.includes('check-in') || text.includes('check in')) return SexualSupportIntent.SEXUAL_HEALTH_CHECK_IN;
    return SexualSupportIntent.GENERAL_SEXUAL_HEALTH;
  }

  mapOption(option: string): SexualSupportIntent | null {
    if (Object.values(SexualSupportIntent).includes(option as SexualSupportIntent)) {
      return option as SexualSupportIntent;
    }
    return null;
  }
}
