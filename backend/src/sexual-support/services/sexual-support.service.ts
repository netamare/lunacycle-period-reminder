import { Injectable, NotFoundException } from '@nestjs/common';
import { SexualHealthService } from '../../sexual-health/sexual-health.service';
import { SexualHealthContextService } from '../../sexual-health/sexual-health-context.service';
import { SexualHealthQuestioningService } from '../../sexual-health/sexual-health-questioning.service';
import { SexualConcern } from '../../sexual-health/enums/sexual-concern.enum';
import { SexualSupportSessionService } from './sexual-support-session.service';
import { SexualSupportIntentService } from './sexual-support-intent.service';
import { SexualSupportSafetyService } from './sexual-support-safety.service';
import { SexualSupportIntent, SexualSupportStatus } from '../enums/sexual-support-intent.enum';
import { SexualSupportOption, SexualSupportResponse, SexualSupportSession, FollowUpQuestion } from '../interfaces/sexual-support.interface';
import { SexualHealthQueryDto } from '../../sexual-health/dto/checkin-query.dto';

@Injectable()
export class SexualSupportService {
  constructor(
    private readonly sessionService: SexualSupportSessionService,
    private readonly intentService: SexualSupportIntentService,
    private readonly safety: SexualSupportSafetyService,
    private readonly sexualHealth: SexualHealthService,
    private readonly contextService: SexualHealthContextService,
    private readonly questioning: SexualHealthQuestioningService,
  ) {}

  options(): SexualSupportOption[] {
    return [
      { key: SexualSupportIntent.SEXUAL_HEALTH_CHECK_IN, label: 'Sexual Health Check-in', description: 'A personalized sexual wellness check-in.' },
      { key: SexualSupportIntent.SEXUAL_ACTIVITY_HISTORY, label: 'Sexual Activity History', description: 'Review previously recorded sexual health information.' },
      { key: SexualSupportIntent.LIBIDO_SUPPORT, label: 'Libido and Sexual Desire', description: 'Understand changes in sexual desire.' },
      { key: SexualSupportIntent.SEXUAL_COMFORT, label: 'Sexual Comfort and Pain', description: 'Support for physical discomfort.' },
      { key: SexualSupportIntent.SEXUAL_SATISFACTION, label: 'Sexual Satisfaction and Wellness', description: 'Reflect on sexual well-being.' },
      { key: SexualSupportIntent.PREGNANCY_CONCERN, label: 'Pregnancy Concern Support', description: 'Pregnancy-related information.' },
      { key: SexualSupportIntent.CONTRACEPTION_SUPPORT, label: 'Contraception Support', description: 'Educational contraception information.' },
      { key: SexualSupportIntent.STI_AWARENESS, label: 'STI Awareness and Prevention', description: 'Nonjudgmental sexual health education.' },
      { key: SexualSupportIntent.CYCLE_SEXUAL_HEALTH, label: 'Cycle and Sexual Health', description: 'Connect cycle and sexual wellness.' },
      { key: SexualSupportIntent.EMOTIONAL_INTIMACY, label: 'Emotional Intimacy and Well-being', description: 'Support for intimacy and boundaries.' },
      { key: SexualSupportIntent.SEXUAL_HEALTH_PATTERNS, label: 'Sexual Health Patterns', description: 'Analyze historical check-ins.' },
      { key: SexualSupportIntent.GENERAL_SEXUAL_HEALTH, label: 'Ask Luna AI', description: 'Ask a free-text sexual health question.' },
    ];
  }

  async summary(userId: string): Promise<Record<string, unknown>> {
    const data = await this.sexualHealth.getSummary(userId, new SexualHealthQueryDto());
    return { summary: data };
  }

  async patterns(userId: string): Promise<Record<string, unknown>> {
    const data = await this.sexualHealth.getPatterns(userId, new SexualHealthQueryDto());
    return { patterns: data };
  }

  async createSession(userId: string): Promise<{ id: string }> {
    const session = this.sessionService.create(userId);
    return { id: session.id };
  }

  async getSession(userId: string, sessionId: string): Promise<SexualSupportSession> {
    const session = this.sessionService.get(sessionId);
    if (!session || session.userId !== userId) throw new NotFoundException('Session not found');
    return session;
  }

  async listSessions(userId: string): Promise<SexualSupportSession[]> {
    return this.sessionService.list(userId);
  }

  async deleteSession(userId: string, sessionId: string): Promise<void> {
    const ok = this.sessionService.delete(sessionId, userId);
    if (!ok) throw new NotFoundException('Session not found');
  }

  async processMessage(userId: string, sessionId: string, message: string, selectedOption?: string): Promise<SexualSupportResponse> {
    const session = this.sessionService.get(sessionId);
    if (!session || session.userId !== userId) throw new NotFoundException('Session not found');

    session.status = SexualSupportStatus.INTENT_DETECTED;
    this.sessionService.addMessage(session, 'user', message);

    let intent: SexualSupportIntent;
    if (selectedOption) {
      const mapped = this.intentService.mapOption(selectedOption);
      intent = mapped ?? this.intentService.detect(message);
    } else {
      intent = this.intentService.detect(message);
    }
    session.selectedIntent = intent;
    session.status = SexualSupportStatus.CONTEXT_RETRIEVED;

    const context = await this.contextService.getSexualHealthContext(userId);
    const urgent = this.safety.isUrgent(message, {
      painSeverity: (context.recentCheckIn as any)?.painSeverity ?? null,
      safetyConcern: context.safetyConcernReported,
    });

    if (urgent) {
      session.status = SexualSupportStatus.URGENT_GUIDANCE;
      const msg = this.safety.urgentMessage();
      this.sessionService.addMessage(session, 'assistant', msg);
      this.sessionService.update(session);
      return {
        success: true,
        sessionId: session.id,
        intent: SexualSupportIntent.URGENT_HEALTH_CONCERN,
        status: session.status,
        message: msg,
        data: { context },
        followUpQuestion: null,
        suggestedActions: ['SEEK_CARE'],
      };
    }

    // Map intent to sexual concern for dynamic questioning
    const concern = this.mapConcern(intent);
    const skipFields = session.answers.map((a) => a.questionId);

    session.status = SexualSupportStatus.ANALYZING;
    if (concern) {
      const q = await this.questioning.getNextQuestion(userId, concern, { skipFields });
      if (q.question) {
        session.status = SexualSupportStatus.WAITING_FOR_USER_INPUT;
        const followUp: FollowUpQuestion = {
          id: q.field ?? 'followup',
          type: 'text',
          required: false,
          allowSkip: true,
          prompt: q.question,
          options: [],
        };
        const msg = q.message ?? 'I have a follow-up question.';
        this.sessionService.addMessage(session, 'assistant', msg);
        this.sessionService.update(session);
        return {
          success: true,
          sessionId: session.id,
          intent,
          status: session.status,
          message: msg,
          data: { knownFacts: q.knownFacts, missingFields: q.missingFields, context },
          followUpQuestion: followUp,
          suggestedActions: [],
        };
      }
    }

    // Generate response
    session.status = SexualSupportStatus.GENERATING_RESPONSE;
    const { message: msg, data } = await this.buildResponse(userId, intent, context);
    session.status = SexualSupportStatus.COMPLETED;
    this.sessionService.addMessage(session, 'assistant', msg);
    this.sessionService.update(session);
    return {
      success: true,
      sessionId: session.id,
      intent,
      status: session.status,
      message: msg,
      data: { ...data, context },
      followUpQuestion: null,
      suggestedActions: this.suggestedActions(intent),
    };
  }

  async submitAnswer(userId: string, sessionId: string, questionId: string, answer: string): Promise<SexualSupportResponse> {
    const session = this.sessionService.get(sessionId);
    if (!session || session.userId !== userId) throw new NotFoundException('Session not found');
    this.sessionService.addAnswer(session, questionId, answer, 'text');
    this.sessionService.addMessage(session, 'user', answer);

    const intent = session.selectedIntent ?? SexualSupportIntent.GENERAL_SEXUAL_HEALTH;
    const concern = this.mapConcern(intent);
    const skipFields = session.answers.map((a) => a.questionId);

    if (concern) {
      const q = await this.questioning.getNextQuestion(userId, concern, { skipFields });
      if (q.question) {
        session.status = SexualSupportStatus.WAITING_FOR_USER_INPUT;
        const followUp: FollowUpQuestion = {
          id: q.field ?? 'followup',
          type: 'text',
          required: false,
          allowSkip: true,
          prompt: q.question,
          options: [],
        };
        const msg = 'Thank you. ' + (q.message ?? 'I have another question.');
        this.sessionService.addMessage(session, 'assistant', msg);
        this.sessionService.update(session);
        return {
          success: true,
          sessionId: session.id,
          intent,
          status: session.status,
          message: msg,
          data: { knownFacts: q.knownFacts, missingFields: q.missingFields },
          followUpQuestion: followUp,
          suggestedActions: [],
        };
      }
    }

    session.status = SexualSupportStatus.COMPLETED;
    const msg = 'Thank you. I will use that information to support you.';
    this.sessionService.addMessage(session, 'assistant', msg);
    this.sessionService.update(session);
    return {
      success: true,
      sessionId: session.id,
      intent,
      status: session.status,
      message: msg,
      data: { answerRecorded: true },
      followUpQuestion: null,
      suggestedActions: this.suggestedActions(intent),
    };
  }

  private mapConcern(intent: SexualSupportIntent): SexualConcern | null {
    switch (intent) {
      case SexualSupportIntent.PREGNANCY_CONCERN:
        return SexualConcern.PREGNANCY_CONCERN;
      case SexualSupportIntent.SEXUAL_COMFORT:
        return SexualConcern.PAIN_OR_DISCOMFORT;
      case SexualSupportIntent.LIBIDO_SUPPORT:
        return SexualConcern.CHANGE_IN_DESIRE;
      case SexualSupportIntent.STI_AWARENESS:
        return SexualConcern.STI_SCREENING_CONCERN;
      case SexualSupportIntent.EMOTIONAL_INTIMACY:
        return SexualConcern.EMOTIONAL_CONCERN;
      case SexualSupportIntent.SEXUAL_HEALTH_CHECK_IN:
        return SexualConcern.SEXUAL_HEALTH_SYMPTOMS;
      default:
        return null;
    }
  }

  private async buildResponse(userId: string, intent: SexualSupportIntent, context: any): Promise<{ message: string; data: Record<string, unknown> }> {
    switch (intent) {
      case SexualSupportIntent.SEXUAL_ACTIVITY_HISTORY: {
        const summary = await this.sexualHealth.getSummary(userId, new SexualHealthQueryDto()).catch(() => null);
        void summary;
        return { message: 'Here is a private summary of your recorded sexual health information. You can review, correct, or delete entries in Sexual Health.', data: {} };
      }
      case SexualSupportIntent.SEXUAL_HEALTH_PATTERNS: {
        const patterns = await this.sexualHealth.getPatterns(userId, new SexualHealthQueryDto()).catch(() => null);
        void patterns;
        return { message: 'I can show patterns once enough check-ins exist. Open Sexual Health > Patterns for details.', data: {} };
      }
      case SexualSupportIntent.CONTRACEPTION_SUPPORT: {
        return { message: 'Contraception methods include condoms, pills, injectables, implants, IUDs, and emergency contraception. Methods differ in STI protection. This is general information, not a prescription.', data: {} };
      }
      case SexualSupportIntent.STI_AWARENESS: {
        return { message: 'STI prevention includes barrier methods, vaccination, and regular testing. Testing window periods vary. Consult a clinician for testing and results.', data: {} };
      }
      case SexualSupportIntent.PREGNANCY_CONCERN: {
        return { message: 'Pregnancy possibility depends on timing and protection. I cannot confirm pregnancy. If your period is late, consider a pregnancy test and consult a clinician.', data: { context } };
      }
      case SexualSupportIntent.CYCLE_SEXUAL_HEALTH: {
        const phase = context?.cyclePhase ?? 'unknown';
        return { message: `Your estimated cycle phase is ${phase}. Cycle phase may relate to desire or comfort, but this is an observed association, not proof of cause.`, data: { cyclePhase: phase } };
      }
      case SexualSupportIntent.LIBIDO_SUPPORT: {
        const desire = context?.averageDesireLevel;
        return { message: `Your recent average desire rating is ${desire ?? 'not recorded'}. Changes in desire can relate to stress, sleep, mood, or cycle phase. Low or high desire is not automatically abnormal.`, data: {} };
      }
      case SexualSupportIntent.SEXUAL_COMFORT: {
        const pain = context?.painReported;
        return { message: `Pain or discomfort during sexual activity is not something to ignore. ${pain ? 'You have reported discomfort before.' : ''} Consider discussing recurring symptoms with a clinician. Do not continue painful activity.`, data: {} };
      }
      case SexualSupportIntent.SEXUAL_SATISFACTION:
      case SexualSupportIntent.EMOTIONAL_INTIMACY: {
        return { message: 'Sexual well-being includes comfort, communication, boundaries, and emotional safety. There is no requirement to be sexually active. I can support you without judgment.', data: {} };
      }
      case SexualSupportIntent.SEXUAL_HEALTH_CHECK_IN: {
        return { message: 'Let us do a quick check-in. I will ask only relevant questions and you can skip any.', data: {} };
      }
      default: {
        return { message: 'I can help with sexual health questions. Choose a topic or ask a question. I use your records only with your consent and never diagnose.', data: {} };
      }
    }
  }

  private suggestedActions(intent: SexualSupportIntent): string[] {
    const actions: string[] = [];
    if (intent !== SexualSupportIntent.SEXUAL_HEALTH_PATTERNS) actions.push('VIEW_PATTERNS');
    if (intent !== SexualSupportIntent.SEXUAL_ACTIVITY_HISTORY) actions.push('VIEW_HISTORY');
    return actions;
  }
}
