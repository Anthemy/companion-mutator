/**
 * 模式状态机
 * 定义 AI 的两种运行模式及其切换逻辑
 */

export type ModeType = "tool" | "companion";

export interface SessionState {
  sessionId: string;
  mode: ModeType;
  createdAt: number;
  lastActivity: number;

  // 伴侣模式专属属性
  companionName: string | null;
  emotionalState: string;
  affectionLevel: number;

  // 记忆数据
  shortTermMemory: Array<{ content: string; timestamp: number }>;
  longTermMemoryIds: string[];

  // 元数据
  metadata: Record<string, unknown>;
}

export class StateMachine {
  private sessions: Map<string, SessionState> = new Map();

  getOrCreateSession(sessionId?: string): SessionState {
    if (sessionId && this.sessions.has(sessionId)) {
      const session = this.sessions.get(sessionId)!;
      session.lastActivity = Date.now();
      return session;
    }

    const newSession: SessionState = {
      sessionId: sessionId || this.generateSessionId(),
      mode: "tool",
      createdAt: Date.now(),
      lastActivity: Date.now(),
      companionName: null,
      emotionalState: "neutral",
      affectionLevel: 0,
      shortTermMemory: [],
      longTermMemoryIds: [],
      metadata: {},
    };

    this.sessions.set(newSession.sessionId, newSession);
    return newSession;
  }

  switchMode(sessionId: string, newMode: ModeType): boolean {
    const session = this.sessions.get(sessionId);
    if (!session) return false;

    if (session.mode !== newMode) {
      session.mode = newMode;
      session.lastActivity = Date.now();
      return true;
    }
    return false;
  }

  getSession(sessionId: string): SessionState | undefined {
    return this.sessions.get(sessionId);
  }

  updateEmotionalState(sessionId: string, emotion: string): void {
    const session = this.sessions.get(sessionId);
    if (session) {
      session.emotionalState = emotion;
    }
  }

  addShortTermMemory(sessionId: string, message: string): void {
    const session = this.sessions.get(sessionId);
    if (session) {
      session.shortTermMemory.push({
        content: message,
        timestamp: Date.now(),
      });
      // 限制短期记忆长度
      if (session.shortTermMemory.length > 50) {
        session.shortTermMemory = session.shortTermMemory.slice(-50);
      }
    }
  }

  private generateSessionId(): string {
    return `session_${Date.now()}_${Math.random().toString(36).substring(2, 9)}`;
  }
}

// 全局状态机实例
let stateMachineInstance: StateMachine | null = null;

export function getStateMachine(): StateMachine {
  if (!stateMachineInstance) {
    stateMachineInstance = new StateMachine();
  }
  return stateMachineInstance;
}
