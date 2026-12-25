import { SexualSupportIntent, SexualSupportStatus } from '../enums/sexual-support-intent.enum';

export interface SexualSupportOption {
  key: SexualSupportIntent;
  label: string;
  description: string;
}

export interface FollowUpQuestion {
  id: string;
  type: 'number' | 'choice' | 'text';
  required: boolean;
  allowSkip: boolean;
  prompt: string;
  options?: string[];
}

export interface SexualSupportResponse {
  success: boolean;
  sessionId: string | null;
  intent: SexualSupportIntent | null;
  status: SexualSupportStatus;
  message: string;
  data: Record<string, unknown>;
  followUpQuestion: FollowUpQuestion | null;
  suggestedActions: string[];
}

export interface SexualSupportSession {
  id: string;
  userId: string;
  selectedIntent: SexualSupportIntent | null;
  status: SexualSupportStatus;
  messages: { role: 'user' | 'assistant'; content: string; createdAt: string }[];
  answers: { questionId: string; answer: string; answerType: string }[];
  createdAt: string;
  updatedAt: string;
}
