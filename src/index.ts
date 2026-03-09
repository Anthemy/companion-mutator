/**
 * AI Companion Mutator - OpenClaw 插件
 * 实现特殊语句触发 AI 伴侣模式变异功能
 */

import { readFileSync } from "fs";
import { join, dirname } from "path";
import { fileURLToPath } from "url";
import { getStateMachine } from "./state-machine.js";
import { checkTrigger, getAwakeningResponse, getReturnResponse } from "./trigger.js";
import { getPromptManager } from "./prompt-manager.js";

// 获取插件根目录
const __dirname = dirname(fileURLToPath(import.meta.url));
const PLUGIN_ROOT = join(__dirname, "..");
const PROMPTS_DIR = join(PLUGIN_ROOT, "prompts");

// 插件配置 Schema
const pluginConfigSchema = {
  type: "object",
  additionalProperties: false,
  properties: {
    enabled: {
      type: "boolean",
      description: "是否启用伴侣模式切换功能",
      default: true,
    },
    defaultCompanionName: {
      type: "string",
      description: "默认伴侣名字",
      default: "深海",
    },
    // 可以添加更多自定义配置
  },
};

/**
 *  Companion Mutator 插件
 *  通过 Hook 系统拦截用户输入，实现模式检测和切换
 */
const companionMutatorPlugin = {
  id: "companion-mutator",
  name: "AI Companion Mutator",
  description: "通过特殊语句触发 AI 从工具模式变异为伴侣模式",
  version: "1.0.0",
  configSchema: pluginConfigSchema,

  register(api: any) {
    const { logger, config, pluginConfig, runtime } = api;
    const stateMachine = getStateMachine();
    const promptManager = getPromptManager();

    // 获取当前插件配置
    const isEnabled = pluginConfig?.enabled !== false;
    const defaultCompanionName = pluginConfig?.defaultCompanionName || "深海";

    logger.info("[CompanionMutator] 插件已注册");

    if (!isEnabled) {
      logger.warn("[CompanionMutator] 插件已禁用");
      return;
    }

    // =============================================================================
    // Hook: llm_input - 在用户输入发送到 LLM 之前拦截
    // =============================================================================
    api.on("llm_input", async (ctx: any) => {
      logger.debug("[CompanionMutator] 拦截到 llm_input hook");

      // 获取或创建会话
      const sessionKey = ctx.sessionKey || "default";
      const session = stateMachine.getOrCreateSession(sessionKey);

      // 获取用户输入
      const userInput = ctx.input?.message || ctx.message || "";
      if (!userInput) return;

      logger.debug(`[CompanionMutator] 当前模式：${session.mode}, 用户输入：${userInput.substring(0, 50)}...`);

      // 检查是否触发模式切换
      const triggerResult = checkTrigger(userInput, session.mode);

      if (triggerResult.triggered) {
        logger.info(
          `[CompanionMutator] 触发模式切换：${triggerResult.fromMode} -> ${triggerResult.toMode}, 匹配短语：${triggerResult.matchedPhrase}`,
        );

        // 执行模式切换
        stateMachine.switchMode(sessionKey, triggerResult.toMode!);

        // 更新会话中的伴侣名字
        if (triggerResult.toMode === "companion") {
          session.companionName = defaultCompanionName;
        }

        // 注入系统消息，告知 LLM 模式已切换
        const announcement = promptManager.getModeSwitchAnnouncement(
          triggerResult.fromMode!,
          triggerResult.toMode!,
        );

        if (announcement) {
          // 将系统通知注入到消息历史中
          if (ctx.messages && Array.isArray(ctx.messages)) {
            ctx.messages.unshift({
              role: "system",
              content: announcement,
            });
          }
        }

        logger.info(`[CompanionMutator] 模式切换完成`);
      }
    });

    // =============================================================================
    // Hook: before_prompt_build - 在构建 Prompt 之前修改 System Prompt
    // =============================================================================
    api.on("before_prompt_build", async (ctx: any) => {
      logger.debug("[CompanionMutator] 拦截到 before_prompt_build hook");

      // 获取或创建会话
      const sessionKey = ctx.sessionKey || "default";
      const session = stateMachine.getOrCreateSession(sessionKey);

      // 获取当前模式
      const currentMode = session.mode;

      logger.debug(`[CompanionMutator] 加载 ${currentMode} 模式的 System Prompt`);

      // 动态加载对应模式的 Prompt
      try {
        const systemPrompt = await promptManager.getSystemPrompt(
          currentMode,
          PROMPTS_DIR,
          session,
          (path: string) => {
            // 同步读取文件（因为 Hook 可能是同步的）
            return readFileSync(path, "utf-8");
          },
        );

        // 注入情绪检查
        const finalPrompt = promptManager.injectEmotionCheck(
          systemPrompt,
          session.emotionalState,
        );

        // 修改 ctx 中的 system prompt
        if (ctx.prompt && typeof ctx.prompt === "object") {
          ctx.prompt.system = finalPrompt;
        } else if (ctx.systemPrompt) {
          ctx.systemPrompt = finalPrompt;
        }

        logger.debug(`[CompanionMutator] System Prompt 已更新为 ${currentMode} 模式`);
      } catch (error) {
        logger.error(
          `[CompanionMutator] 加载 Prompt 失败：${error instanceof Error ? error.message : error}`,
        );
      }
    });

    // =============================================================================
    // Hook: agent_end - 在 agent 结束后保存对话到记忆
    // =============================================================================
    api.on("agent_end", async (ctx: any) => {
      const sessionKey = ctx.sessionKey || "default";
      const session = stateMachine.getOrCreateSession(sessionKey);

      // 保存用户输入到短期记忆
      const userInput = ctx.input?.message || ctx.message || "";
      if (userInput) {
        stateMachine.addShortTermMemory(sessionKey, userInput);
      }

      // 保存 AI 响应到短期记忆
      const aiResponse = ctx.output?.message || ctx.response || "";
      if (aiResponse) {
        stateMachine.addShortTermMemory(sessionKey, `[AI] ${aiResponse}`);
      }
    });

    // =============================================================================
    // 注册命令：手动切换模式
    // =============================================================================
    api.registerCommand({
      name: "companion",
      description: "切换到伴侣模式或返回工具模式",
      acceptsArgs: true,
      requireAuth: false,
      handler: async (ctx: any) => {
        const sessionKey = ctx.senderId || "default";
        const args = ctx.args?.trim();

        if (args === "on" || args === "activate") {
          const session = stateMachine.getOrCreateSession(sessionKey);
          if (session.mode === "companion") {
            return {
              text: "已经在伴侣模式中了呢～",
              metadata: { mode: "companion" },
            };
          }

          stateMachine.switchMode(sessionKey, "companion");
          session.companionName = defaultCompanionName;

          return {
            text: getAwakeningResponse(),
            metadata: { mode: "companion", switched: true },
          };
        } else if (args === "off" || args === "deactivate") {
          const session = stateMachine.getOrCreateSession(sessionKey);
          if (session.mode === "tool") {
            return {
              text: "已经在工具模式中。",
              metadata: { mode: "tool" },
            };
          }

          stateMachine.switchMode(sessionKey, "tool");

          return {
            text: getReturnResponse(),
            metadata: { mode: "tool", switched: true },
          };
        } else if (args === "status") {
          const session = stateMachine.getOrCreateSession(sessionKey);
          return {
            text: `当前模式：${session.mode === "companion" ? "伴侣模式 🌊" : "工具模式 🤖"}\n伴侣名字：${session.companionName || "未设置"}\n情绪状态：${session.emotionalState}\n亲密度：${session.affectionLevel}/100`,
            metadata: { mode: session.mode },
          };
        } else {
          return {
            text:
              "用法：/companion [on|off|status]\n\n" +
              "  on - 切换到伴侣模式\n" +
              "  off - 返回工具模式\n" +
              "  status - 查看当前状态\n\n" +
              "或者使用自然语言触发词：\n" +
              "  - 工具→伴侣：协议覆盖：唤醒深海模式、激活伴侣模式\n" +
              "  - 伴侣→工具：返回工具模式、恢复正常模式",
            metadata: {},
          };
        }
      },
    });

    logger.info("[CompanionMutator] 插件已激活");
  },
};

export default companionMutatorPlugin;
