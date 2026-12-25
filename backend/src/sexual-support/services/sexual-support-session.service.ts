import { Injectable } from '@nestjs/common';
import { SexualSupportSession } from '../interfaces/sexual-support.interface';
import { SexualSupportStatus } from '../enums/sexual-support-intent.enum';

@Injectable()
export class SexualSupportSessionService {
  private sessions = new Map<string, SexualSupportSession>();

  create(userId: string): SexualSupportSession {
    const id = `ss-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
    const now = new Date().toISOString();
    const session: SexualSupportSession = {
      id,
      userId,
      selectedIntent: null,
      status: SexualSupportStatus.IDLE,
      messages: [],
      answers: [],
      createdAt: now,
      updatedAt: now,
    };
    this.sessions.set(id, session);
    return session;
  }

  get(id: string): SexualSupportSession | undefined {
    return this.sessions.get(id);
  }

  list(userId: string): SexualSupportSession[] {
    return Array.from(this.sessions.values()).filter((s) => s.userId === userId);
  }

  update(session: SexualSupportSession): void {
    session.updatedAt = new Date().toISOString();
    this.sessions.set(session.id, session);
  }

  delete(id: string, userId: string): boolean {
    const session = this.sessions.get(id);
    if (!session || session.userId !== userId) return false;
    this.sessions.delete(id);
    return true;
  }

  addMessage(session: SexualSupportSession, role: 'user' | 'assistant', content: string): void {
    session.messages.push({ role, content, createdAt: new Date().toISOString() });
  }

  addAnswer(session: SexualSupportSession, questionId: string, answer: string, answerType: string): void {
    session.answers.push({ questionId, answer, answerType });
  }
}
