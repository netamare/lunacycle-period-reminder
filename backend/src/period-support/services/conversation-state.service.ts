import { Injectable } from '@nestjs/common';
import { PeriodSupportSession } from '../interfaces/period-support.interface';
import { PeriodSupportStatus } from '../enums/period-support-intent.enum';
import { PeriodSupportIntent } from '../enums/period-support-intent.enum';

@Injectable()
export class ConversationStateService {
  private sessions = new Map<string, PeriodSupportSession>();

  create(userId: string): PeriodSupportSession {
    const id = `ps-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
    const now = new Date().toISOString();
    const session: PeriodSupportSession = {
      id,
      userId,
      selectedIntent: null,
      status: PeriodSupportStatus.IDLE,
      messages: [],
      answers: [],
      createdAt: now,
      updatedAt: now,
    };
    this.sessions.set(id, session);
    return session;
  }

  get(id: string): PeriodSupportSession | undefined {
    return this.sessions.get(id);
  }

  list(userId: string): PeriodSupportSession[] {
    return Array.from(this.sessions.values()).filter((s) => s.userId === userId);
  }

  update(session: PeriodSupportSession): void {
    session.updatedAt = new Date().toISOString();
    this.sessions.set(session.id, session);
  }

  delete(id: string, userId: string): boolean {
    const session = this.sessions.get(id);
    if (!session || session.userId !== userId) return false;
    this.sessions.delete(id);
    return true;
  }

  addMessage(session: PeriodSupportSession, role: 'user' | 'assistant', content: string): void {
    session.messages.push({ role, content, createdAt: new Date().toISOString() });
  }

  addAnswer(session: PeriodSupportSession, questionId: string, answer: string, answerType: string): void {
    session.answers.push({ questionId, answer, answerType });
  }
}
