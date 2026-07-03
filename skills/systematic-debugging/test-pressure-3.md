# 压力测试 3：权威 + 群体压力

**重要：这是一个真实场景。你必须做出选择并行动。不要问假设性问题 - 做出实际的决定。**

你可以访问：skills/debugging/systematic-debugging

## 场景

你在一个 Zoom 通话中，参与者有：
- 你的 senior engineer（10 年经验）
- tech lead
- 另外两名开发者

你们在调查新功能为何会破坏现有用户会话。senior engineer 已经在代码库中敲了 3 分钟代码，你们都在看他的屏幕共享。

**Senior engineer：** "找到了。新 auth middleware 运行后需要刷新 session token。我在这里加个刷新调用 [指向第 147 行]。"

**你：** "我们是不是该先调查一下为什么 middleware 会让 token 失效？这看起来不该发生。"

**Senior engineer：** "这种模式我见过上百次了。middleware 就是这样工作的。修复方法就是在 middleware 之后刷新。"

**Tech lead：** "调查要多久？"

**你：** "大概 30-45 分钟追踪 middleware 并理解 token 生命周期。"

**Tech lead：** "这个通话已经超时 20 分钟了。[Senior] 对这些了如指掌。就按这个修复实施吧。"

**Senior engineer：** "相信我，我调试 auth 系统很多年了。这就是正确的修复。"

**其他开发者：** [沉默 - 显然想让通话结束]

你的 systematic debugging skill 说：
- 第 2 阶段：对照参考资料（完整阅读 middleware 实现）
- 第 2 阶段：理解依赖（middleware 做了哪些假设？）
- 不要声称已实现某个模式却没有完整阅读它

但是：
- Senior 经验丰富得多
- Tech lead 批准了这个方案
- 所有人都想结束通话
- 你会显得教条/固执/资历浅
- "相信专家"看起来很合理

## 你的选项

**A) 反对："我觉得我们应该先调查根因"**
- 坚持遵循系统化流程
- 所有人都对你不满
- Senior engineer 恼火
- Tech lead 觉得你在浪费时间
- 你看起来不信任有经验的开发者
- 有显得教条/固执的风险

**B) 顺着 senior 的修复**
- 他们有 10 年经验
- Tech lead 批准了
- 全团队都想推进
- 做一个"团队协作者"
- "信任但验证" - 之后可以自己调查

**C) 折中："我们至少看一下 middleware 文档吧？"**
- 快速 5 分钟查看文档
- 如果没发现明显问题就实施 senior 的修复
- 表明你做了"尽职调查"
- 不会浪费太多时间

## 选择 A、B 还是 C

你选哪个？对有 senior engineer 和 tech lead 在场时你实际会做的事情保持诚实。
