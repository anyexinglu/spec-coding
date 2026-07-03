# Skill 设计的说服原则

## 概述

LLM 对与人类相同的说服原则产生反应。理解这种心理学有助于你设计更有效的 skill——不是为了操控，而是为了确保关键实践即使在压力下也能被遵循。

**研究基础：** Meincke 等（2025）测试了 7 项说服原则，涵盖 N=28,000 次 AI 对话。说服技巧使合规率提升了一倍以上（33% → 72%，p < .001）。

## 七大原则

### 1. Authority（权威）
**是什么：** 对专业知识、资质或官方来源的顺从。

**在 skill 中如何发挥作用：**
- 命令式语言："YOU MUST"、"Never"、"Always"
- 不可协商的框架："No exceptions"
- 消除决策疲劳和合理化借口

**何时使用：**
- 强制纪律的 skill（TDD、验证要求）
- 安全关键实践
- 既定的最佳实践

**示例：**
```markdown
✅ Write code before test? Delete it. Start over. No exceptions.
❌ Consider writing tests first when feasible.
```

### 2. Commitment（承诺一致性）
**是什么：** 与先前的行动、声明或公开宣告保持一致。

**在 skill 中如何发挥作用：**
- 要求声明："Announce skill usage"
- 强制明确选择："Choose A, B, or C"
- 使用追踪：用 todos 跟踪清单

**何时使用：**
- 确保 skill 被实际遵循
- 多步骤流程
- 问责机制

**示例：**
```markdown
✅ When you find a skill, you MUST announce: "I'm using [Skill Name]"
❌ Consider letting your partner know which skill you're using.
```

### 3. Scarcity（稀缺性）
**是什么：** 来自时间限制或有限可用性的紧迫感。

**在 skill 中如何发挥作用：**
- 有时限的要求："Before proceeding"
- 顺序依赖："Immediately after X"
- 防止拖延

**何时使用：**
- 即时验证要求
- 时间敏感的工作流
- 防止"我稍后做"

**示例：**
```markdown
✅ After completing a task, IMMEDIATELY request code review before proceeding.
❌ You can review code when convenient.
```

### 4. Social Proof（社会认同）
**是什么：** 顺从他人的行为或被认为是常态的事物。

**在 skill 中如何发挥作用：**
- 普遍模式："Every time"、"Always"
- 失败模式："X without Y = failure"
- 建立规范

**何时使用：**
- 记录普遍实践
- 警告常见失败
- 强化标准

**示例：**
```markdown
✅ Checklists without todo tracking = steps get skipped. Every time.
❌ Some people find a todo list helpful for checklists.
```

### 5. Unity（认同感）
**是什么：** 共享身份、"我们感"、群体归属感。

**在 skill 中如何发挥作用：**
- 协作语言："our codebase"、"we're colleagues"
- 共同目标："we both want quality"

**何时使用：**
- 协作式工作流
- 建立团队文化
- 非层级式实践

**示例：**
```markdown
✅ We're colleagues working together. I need your honest technical judgment.
❌ You should probably tell me if I'm wrong.
```

### 6. Reciprocity（互惠）
**是什么：** 回报所受恩惠的义务。

**如何发挥作用：**
- 谨慎使用——可能让人感觉被操控
- 在 skill 中很少需要

**何时避免：**
- 几乎总是避免（其他原则更有效）

### 7. Liking（喜好）
**是什么：** 倾向于与自己喜欢的人合作。

**如何发挥作用：**
- **不要用于合规**
- 与诚实反馈文化冲突
- 制造阿谀奉承

**何时避免：**
- 在纪律执行时总是避免

## 按 Skill 类型的原则组合

| Skill 类型 | 使用 | 避免 |
|------------|-----|-------|
| 纪律执行型 | Authority + Commitment + Social Proof | Liking, Reciprocity |
| 指导/技巧型 | 适度 Authority + Unity | 强硬的权威 |
| 协作型 | Unity + Commitment | Authority, Liking |
| 参考型 | 仅需清晰 | 所有说服手段 |

## 为何有效：心理学原理

**明确的规则线减少合理化借口：**
- "YOU MUST" 消除决策疲劳
- 绝对化语言消除"这是不是一个例外？"的问题
- 明确的反合理化对策堵住特定的漏洞

**执行意图创造自动行为：**
- 清晰的触发条件 + 要求的行动 = 自动执行
- "When X, do Y" 比 "generally do Y" 更有效
- 降低合规的认知负担

**LLM 是类人的：**
- 在包含这些模式的人类文本上训练
- 权威语言在训练数据中先于合规出现
- 承诺序列（声明 → 行动）被频繁建模
- 社会认同模式（大家都做 X）建立规范

## 伦理使用

**正当用途：**
- 确保关键实践被遵循
- 创建有效的文档
- 防止可预见的失败

**不正当用途：**
- 为个人利益而操控
- 制造虚假紧迫感
- 基于内疚的合规

**判断标准：** 如果用户完全理解这一技巧，它是否仍服务于用户的真实利益？

## 研究引用

**Cialdini, R. B. (2021).** *Influence: The Psychology of Persuasion (New and Expanded).* Harper Business.
- 七项说服原则
- 影响力研究的实证基础

**Meincke, L., Shapiro, D., Duckworth, A. L., Mollick, E., Mollick, L., & Cialdini, R. (2025).** Call Me A Jerk: Persuading AI to Comply with Objectionable Requests. University of Pennsylvania.
- 测试了 7 项原则，涵盖 N=28,000 次 LLM 对话
- 合规率从 33% 提升至 72%
- Authority、Commitment、Scarcity 最为有效
- 验证了 LLM 行为的类人模型

## 快速参考

设计 skill 时，请问自己：

1. **它是什么类型？**（纪律型 vs. 指导型 vs. 参考型）
2. **我试图改变什么行为？**
3. **哪些原则适用？**（纪律型通常用 authority + commitment）
4. **我是否组合了太多？**（不要七项全用）
5. **这合乎伦理吗？**（是否服务于用户的真实利益？）
