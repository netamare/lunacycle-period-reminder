import { Injectable } from '@nestjs/common';
import { SexualHealthContextService } from './sexual-health-context.service';
import { SexualConcern } from './enums/sexual-concern.enum';
import {
  SexualHealthCheckInRecord,
  SexualHealthContext,
} from './interfaces/sexual-health.interface';

export interface QuestionCandidate {
  field: string;
  question: string;
  sensitive?: boolean;
}

export interface SexualHealthQuestion {
  concern: SexualConcern;
  question: string | null;
  field: string | null;
  sensitive: boolean;
  urgent: boolean;
  stopRoutineQuestions: boolean;
  message: string | null;
  missingFields: string[];
  knownFacts: Record<string, unknown>;
}

const SUPPORT_MESSAGE =
  'Your safety matters. You do not have to share details. A trusted person or a local support service can help if you want support.';

const URGENT_MESSAGE =
  'Your symptoms could need urgent medical care. Please contact a doctor or an emergency service now. This assistant cannot diagnose you.';

const QUESTIONS: Record<SexualConcern, QuestionCandidate[]> = {
  [SexualConcern.PREGNANCY_CONCERN]: [
    {
      field: 'protectionFailure',
      question: 'Did any protection method fail, such as a broken condom?',
    },
    {
      field: 'possibleSpermExposure',
      question: 'Do you think sperm may have entered the vagina?',
      sensitive: true,
    },
    {
      field: 'emergencyContraceptionUsed',
      question: 'Have you used emergency contraception since then?',
      sensitive: true,
    },
    {
      field: 'pregnancyTestStatus',
      question: 'Have you taken a pregnancy test, and what was the result?',
      sensitive: true,
    },
  ],
  [SexualConcern.PROTECTION_FAILURE]: [
    {
      field: 'protectionFailure',
      question: 'What protection method was in use?',
    },
    {
      field: 'possibleSpermExposure',
      question: 'Do you think sperm may have entered the vagina?',
      sensitive: true,
    },
    {
      field: 'emergencyContraceptionUsed',
      question: 'Have you used emergency contraception since then?',
      sensitive: true,
    },
  ],
  [SexualConcern.SEXUAL_HEALTH_SYMPTOMS]: [
    {
      field: 'symptoms',
      question:
        'Which symptoms do you have, such as itching, burning or unusual discharge?',
    },
    {
      field: 'symptomOnsetDate',
      question: 'When did the symptoms start?',
    },
    {
      field: 'symptomSeverity',
      question: 'How severe are the symptoms from 1 to 10?',
    },
    {
      field: 'lastScreeningDate',
      question: 'When was your last sexual health screening?',
      sensitive: true,
    },
    {
      field: 'interestedInTestingInfo',
      question: 'Would information about testing services help you?',
    },
  ],
  [SexualConcern.PAIN_OR_DISCOMFORT]: [
    {
      field: 'painExperienced',
      question: 'Did you feel pain or discomfort?',
    },
    {
      field: 'painSeverity',
      question: 'How strong is the pain from 1 to 10?',
    },
    {
      field: 'painLocation',
      question: 'Where do you feel the pain?',
      sensitive: true,
    },
    {
      field: 'painTiming',
      question: 'When does the pain happen, for example during or after activity?',
      sensitive: true,
    },
    {
      field: 'bleedingAfterActivity',
      question: 'Did you have bleeding after the activity?',
      sensitive: true,
    },
    {
      field: 'recurringDiscomfort',
      question: 'Has this discomfort happened more than once?',
    },
  ],
  [SexualConcern.CHANGE_IN_DESIRE]: [
    {
      field: 'desireLevel',
      question: 'How would you rate your sexual desire from 1 to 10?',
      sensitive: true,
    },
    {
      field: 'desireChange',
      question: 'Is this higher or lower than usual for you?',
      sensitive: true,
    },
    {
      field: 'desireFactors',
      question: 'Do any factors affect this, such as stress, sleep or medicine?',
    },
    {
      field: 'desireConcerns',
      question: 'Is this change a concern for you?',
    },
  ],
  [SexualConcern.EMOTIONAL_CONCERN]: [
    {
      field: 'emotionalComfort',
      question: 'How comfortable did you feel from 1 to 10?',
      sensitive: true,
    },
    {
      field: 'emotions',
      question: 'Which emotions did you notice?',
      sensitive: true,
    },
    {
      field: 'anxietyLevel',
      question: 'How strong is your anxiety from 1 to 10?',
      sensitive: true,
    },
    {
      field: 'relationshipConcerns',
      question: 'Do you have concerns about your relationship?',
      sensitive: true,
    },
  ],
  [SexualConcern.STI_SCREENING_CONCERN]: [
    {
      field: 'lastScreeningDate',
      question: 'When was your last sexual health screening?',
      sensitive: true,
    },
    {
      field: 'screeningConcerns',
      question: 'Do you have concerns about your screening result?',
      sensitive: true,
    },
    {
      field: 'interestedInTestingInfo',
      question: 'Would information about testing services help you?',
    },
  ],
  [SexualConcern.CONSENT_AND_SAFETY]: [
    {
      field: 'consentStatus',
      question:
        'Do you want to record whether the activity was consensual? You can skip this.',
      sensitive: true,
    },
    {
      field: 'safetyConcern',
      question:
        'Do you have a safety concern you want support with? You can skip this.',
      sensitive: true,
    },
  ],
};

@Injectable()
export class SexualHealthQuestioningService {
  constructor(
    private readonly contextService: SexualHealthContextService,
  ) {}

  private isKnown(context: SexualHealthContext, field: string): boolean {
    const recent = context.recentCheckIn as
      | Partial<SexualHealthCheckInRecord>
      | null;
    if (!recent) return false;
    const value = (recent as Record<string, unknown>)[field];
    if (value === undefined || value === null) return false;
    if (Array.isArray(value)) return value.length > 0;
    if (typeof value === 'string') return value.trim().length > 0;
    return true;
  }

  private isUrgent(context: SexualHealthContext): boolean {
    const recent = context.recentCheckIn as
      | Partial<SexualHealthCheckInRecord>
      | null;
    const painSeverity = recent?.painSeverity ?? null;
    const symptomSeverity = recent?.symptomSeverity ?? null;
    const averagePain = context.averagePainSeverity;
    if (painSeverity !== null && painSeverity >= 8) return true;
    if (symptomSeverity !== null && symptomSeverity >= 8) return true;
    if (averagePain !== null && averagePain >= 8) return true;
    if (
      recent?.bleedingAfterActivity === true &&
      painSeverity !== null &&
      painSeverity >= 7
    ) {
      return true;
    }
    return false;
  }

  private needsSupport(context: SexualHealthContext): boolean {
    const recent = context.recentCheckIn as
      | Partial<SexualHealthCheckInRecord>
      | null;
    return (
      context.consentStatus === 'non_consensual' ||
      recent?.consentStatus === 'non_consensual' ||
      context.safetyConcernReported === true
    );
  }

  private knownFacts(
    context: SexualHealthContext,
    fields: string[],
  ): Record<string, unknown> {
    const recent = (context.recentCheckIn ?? {}) as Record<string, unknown>;
    const facts: Record<string, unknown> = {};
    for (const field of fields) {
      if (this.isKnown(context, field)) facts[field] = recent[field];
    }
    return facts;
  }

  async getNextQuestion(
    authenticatedUserId: string,
    concern: SexualConcern,
    options: { days?: number; skipFields?: string[] } = {},
  ): Promise<SexualHealthQuestion> {
    const context = await this.contextService.getSexualHealthContext(
      authenticatedUserId,
      { days: options.days },
    );
    return this.selectQuestion(concern, context, options.skipFields ?? []);
  }

  selectQuestion(
    concern: SexualConcern,
    context: SexualHealthContext,
    skipFields: string[] = [],
  ): SexualHealthQuestion {
    const candidates = QUESTIONS[concern] ?? [];
    const fields = candidates.map((candidate) => candidate.field);
    const facts = this.knownFacts(context, fields);
    const missingFields = fields.filter(
      (field) => !(field in facts) && !skipFields.includes(field),
    );

    const base = {
      concern,
      missingFields,
      knownFacts: facts,
    };

    if (!context.personalizationEnabled) {
      if (this.isUrgent(context)) {
        return {
          ...base,
          question: null,
          field: null,
          sensitive: false,
          urgent: true,
          stopRoutineQuestions: true,
          message: URGENT_MESSAGE,
        };
      }
    }

    if (this.isUrgent(context)) {
      return {
        ...base,
        question: null,
        field: null,
        sensitive: false,
        urgent: true,
        stopRoutineQuestions: true,
        message: URGENT_MESSAGE,
      };
    }

    if (this.needsSupport(context)) {
      return {
        ...base,
        question: null,
        field: null,
        sensitive: true,
        urgent: false,
        stopRoutineQuestions: true,
        message: SUPPORT_MESSAGE,
      };
    }

    const next = candidates.find(
      (candidate) =>
        !(candidate.field in facts) && !skipFields.includes(candidate.field),
    );

    if (!next) {
      return {
        ...base,
        question: null,
        field: null,
        sensitive: false,
        urgent: false,
        stopRoutineQuestions: true,
        message:
          'I have the details you shared so far. Tell me what else would help you.',
      };
    }

    return {
      ...base,
      question: next.question,
      field: next.field,
      sensitive: next.sensitive ?? false,
      urgent: false,
      stopRoutineQuestions: false,
      message: null,
    };
  }
}
