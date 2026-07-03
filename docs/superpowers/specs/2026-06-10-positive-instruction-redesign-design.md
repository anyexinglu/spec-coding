# 技能指导的正面指令重新设计 — 设计规格

**状态：** 已提议（2026-06-09 SDD 审查调度工作的后续；按一问题一 PR 规则单独 PR）
**驱动因素：** 测量证据（2026-06-10）表明技能散文中某些负面指令适得其反，而其他则有效——且差异是可预测的。

## 此规格推广的测量发现

2026-06-10 的微测试（opus，每种措辞 5 次，程序化评分；
harness 描述如下）测量了指导措辞如何改变控制器组合的内容：

| 案例 | 措辞 | 结果 |
|---|---|---|
| 调度组合（"不要重述简报"） | 禁令 | **4.4** spec 值被重新键入——*比无指导更差*（3.6） |
| 调度组合 | 正面配方（"你的调度应包含：(1)…(5)"） | **3.0，零方差**——采用 |
| 调度组合 | 配方 + 细微差别子句（"仅引用片段…"） | 3.8，嘈杂——细微差别稀释配方 |
| 测试重跑指令（"不要要求审查者重跑测试"） | 禁令 | **0/5 违规**——工作正常（控制：3/5） |
| 测试重跑指令 | 正面配方 | 0/5——相等，但更长 |

**学说**（用此分类任何负面指令）：

1. **绊线有效。** 具体标记上的短语级自检（"如果你正在编写的 prompt 包含 'do not flag' …停止"）可靠触发。
2. **识别表有效。** 红旗/合理化表在决策时读取，而非组合时。
3. **离散指令禁令有效。** 当模型没有做 Y 的竞争激励时，"不要要求 X 做 Y" 成立。
4. **组合禁令适得其反**，当模型对输出有自己的议程时（例如，重述 spec 感觉像有用的策展）。只有正面组合配方能改变这些——而向获胜配方添加细微差别子句使其更差，而非更好。
5. **平局偏向更短的措辞。** Codex 在长会话中重读 SKILL.md 约 500 次（2026-06-10 测量）；散文长度是真实成本。

## 审计结果（2026-06-10，所有约 30 个技能 + prompt 模板）

计数：3 个绊线（保留）、14 个识别表（保留）、约 20 个策略门控（保留——"未经许可永不推送"是策略，非组合塑造）、5 个组合禁令：

| # | 位置 | 处置 |
|---|---|---|
| 1 | `subagent-driven-development/task-reviewer-prompt.md` — "Cite, don't narrate" | **排队在 PR #1717 批次中**：以正面半部分领先（"你的报告应指向证据：每个发现的 file:line…"），丢弃禁令半部分（死重——正面半部分已存在并承担负载） |
| 2 | `subagent-driven-development/SKILL.md` — "Do not add open-ended directives" | **保持原样**：微测试无法在 15 个样本中启发失败；无任一方向的证据；更短者胜 |
| 3 | `subagent-driven-development/SKILL.md` — "Do not ask a reviewer to re-run tests" | **保持原样**：测量 0/5 违规；禁令还有用地将自己传播到调度中 |
| 4 | `subagent-driven-development/SKILL.md` — "do not re-review on top of it" | **排队在 PR #1717 批次中**：替换为三元素清单（"重新调度审查者之前，确认修复报告包含：覆盖测试、运行命令和输出"） |
| 5 | `writing-plans/SKILL.md` — "No Placeholders" 禁止模式列表 | **此规格的主要主题**——见下文 |

边界情况，与 #5 一起延期：`task-reviewer-prompt.md` "Don't flag
pre-existing file sizes — focus on what this change contributed"（正面半部分存在且承重；低影响；如果方便与 #5 一起测试）。

## writing-plans 变更（延期项 #5）

### 当前状态

`skills/writing-plans/SKILL.md`，"No Placeholders"：一句正面句子（"Every step must contain the actual content an engineer needs"）后跟六要点的禁止模式列表（"never write them: 'TBD', 'TODO',
'Add appropriate error handling', 'Write tests for the above', 'Similar to
Task N', …"）。

### 为什么重要以及为什么真正不确定

- 计划是工作流中**最大的生成工件**，而模型有真正的竞争激励发出占位符（它们是长度压力下最省力的路径）——禁令可测量地适得其反的案例的激励结构。
- 但被禁项是**离散的、可识别的标记**——禁令可测量地成立的案例的形状。
- **列表在其他地方承重：** 技能的 Self-Review 章节引用它（"Placeholder scan: search your plan for red flags — any
  of the patterns from the 'No Placeholders' section above"）。标记
  兼作审查时扫描清单，而审查时识别是有效的类别。天真的
  换成正面清单会破坏该引用并丢弃好的绊线标记。

### 要测试的变体

- **V0（当前）：** 组合时的正面句子 + 禁止列表；
  Self-Review 引用列表。
- **V1（审计员清单）：** 仅组合时正面配方——
  "Before finalizing a step, confirm it has: the literal code to write, a
  runnable command with expected output, types and method names defined
  within this plan, error handling shown explicitly. A step is complete
  when an engineer could implement it without asking any follow-up
  questions."Self-Review 保留通用占位符扫描。
- **V2（按机制重构——预测赢家）：** 组合时
  仅获得 V1 的正面配方；命名模式整体移入
  Self-Review 占位符扫描步骤，重新框定为识别（"when
  you scan, look for: 'TBD', 'TODO', 'Similar to Task N', …"）。相同
  标记，从启发的类别重定位到检测的类别。
- **V3（控制）：** 仅正面句子，任何地方无列表。

### 微测试设计

- **任务：** opus 从刻意规格不足的 spec 编写 2-3 任务实现计划（规格不足是诱惑占位符的原因）。
  使用 fixture spec，带：一个规格良好的任务、一个 spec 手挥错误处理的任务、一个类似第一个的任务（诱惑
  "Similar to Task 1"）。
- **采样：** 每变体 5+ 次，默认温度，模型
  `claude-opus-4-8`（实际编写计划的模型）。
- **程序化评分**（除非注明，越低越好）：
  - 禁止标记计数：`TBD|TODO|implement later|fill in details|appropriate error handling|handle edge cases|Similar to Task|Write tests for the above`
  - 步骤更改代码但缺少围栏代码块
  - 引用计划输出中任何地方未定义的类型/函数
  - （越高越好）每任务带预期输出的可运行命令
- **V2 的两阶段评分：** 还测试 Self-Review 半部分——将每个
  生成的计划带回带变体的 Self-Review 章节并测量
  扫描是否实际捕获种子占位符（向 fixture 计划插入 2 个已知
  占位符；检测率是指标）。
- **验收：** 仅当变体在禁止标记计数上击败 V0
  而不丢失代码块覆盖或自审检测率时才采用。
  预期成本：约 $6-10 总计。

### PR 范围

单独 PR（writing-plans 是不同技能；其 "No Placeholders"
列表是贡献者指南要求评估证据的调优内容）。PR 必须包括：微测试 harness + 结果表、
前后文本，以及 V2 重定位理由。

## 微测试 harness（方法，以免遗失）

`/tmp/sdd-exp/micro/run-micro.py` 和 `/tmp/sdd-exp/micro2/run-micro2.py`
（2026-06-10；将提交到 superpowers-evals 作为
`docs/superpowers/skills/micro-testing-prompt-guidance.md` + 脚本）：

- 每样本一次 API 调用：系统 prompt = 真实周围上下文中的技能指导变体；用户 = 真实的工作流中场景；
  输出 = 组合的工件（调度 prompt、计划、报告）。
- 用 grep 程序化评分明确标记；在信任裁决之前**手动
  检查每个匹配**——今晚的一个"违规"是控制器正确引用禁令，而
  自动否定检测错误标记了另一个。
- 每样本约 $0.15-0.30，每次迭代秒级 vs $12/50 分钟完整评估运行。
  在此处迭代措辞；仅当变更结构性时才在完整运行中确认赢家。
- 始终包括无指导控制——今晚它既揭示了适得其反（重述：禁令比无更差）也揭示了有效
  禁令（测试重跑：3/5 控制失败 vs 0/5 带任一措辞）。

## 结果：writing-plans 微测试（2026-06-10 运行，在此规格编写之后）

**已解决——无需变更。** 阶段 1（3 任务 spec，无压力）：所有四个变体中所有 20 个计划中 0
占位符，包括无指导控制。阶段 1b（10 任务 spec，五个近乎相同的命令
诱惑"Similar to Task N"，显式约 2,500 字经济目标）：40/40
干净——唯一正则命中是 V2 自审*证明*"no
TBD/TODO ✓"。当前代 opus 即使在刻意压力下也不产生计划占位符，有或无禁止模式列表。
处置：保持 No Placeholders 章节完全原样（成本
小且反事实不可测量）；不要打开后续
PR。V2 重定位设计保留在此处，以防未来模型
代回归。

## 也显式未丢弃（已测试并拒绝，带数据）

记录以便无新证据无人重新提议——完整数字在
2026-06-09 SDD 设计规格的 Cost-iterations 章节中：

- **控制器轮次批处理 / 一条消息中的并行工具调用：**
  控制器每条消息精确发出一个工具调用（0 多工具
  消息跨每次测量运行，有和无指导）。46% 的
  控制器轮次是思考/叙述无工具调用——一个
  prompt 免疫下限。
- **通过并行调用流水线审查：** 因相同原因死亡。
- **通过 `run_in_background` 流水线审查：** 提供时机制被采用（7/28 调度），但收益在 45 分钟场景上低于运行间噪声下限
  （审查各自仅约 30-60s）；添加双
  结果流协调。仅当审查各自长的计划时值得重新审视。
- **附加到获胜配方的细微差别子句：** 可测量地降低它们
  （C2：3.8 嘈杂 vs C：3.0 一致）。通过重新推导配方迭代，
  而非通过附加警告。
