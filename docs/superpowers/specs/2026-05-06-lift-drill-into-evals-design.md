# 将 Drill 提升到 superpowers 作为 `evals/` — 设计

## 背景

Drill 是一个 Python 技能合规基准，位于其自己的仓库 `obra/drill`。它驱动真实的 tmux 会话，运行一个 LLM actor 作为模拟用户，运行一个 LLM verifier 处理结果转录，并按场景报告通过/失败。它支持 Claude Code、Codex、Gemini CLI，以及（按最近提交）OpenCode 和 Copilot CLI。

Drill 已经是 superpowers 的*事实*评估 harness。drill 仓库中的 PRI-1397 提交系列将约 22 个 superpowers bash 测试提升为 drill 场景，最近的 superpowers 提交（`a2292c5`）显式移除了一个冗余 bash 测试，消息为*"replaced by drill behavioral coverage"*。迁移动力存在；此规格完成它。

此工作将 drill 移入 superpowers 下的 `evals/`，在逐文件验证 drill 场景覆盖后删除冗余 bash 测试，并更新文档以便贡献者落入新结构。

## 目标

1. `evals/` 是 superpowers 中的规范评估 harness——完整 drill 源代码、场景、fixtures、prompts、后端配置和测试。
2. `superpowers/tests/` 中已逐文件验证被 drill 场景 100% 覆盖的 bash 测试被删除；其余保留。
3. `tests/`（插件基础设施：bash + node + python 集成测试）和 `evals/`（带 actor + verifier 的 LLM 行为）之间的分离有意义且有文档记录。
4. 顶层文档（`README.md`、`CLAUDE.md`、`docs/testing.md`）将贡献者指向正确位置。
5. 独立 `obra/drill` 仓库继续存在（此 PR 不触碰它），并在此 PR 合并后作为单独手动步骤归档。

## 非目标

- **CI 集成。** 此处仅手动。自然的后续是"分层"：每个 PR 上快速子集，每晚完整扫描 + 按需。那需要 API 预算决策、GitHub Actions 密钥和带 `tmux` + `node` + `python` + `claude` / `codex` / `gemini` CLI 的 runner 镜像。范围外。
- **场景与技能同地。** 场景保持集中在 `evals/scenarios/`。如果后来决定每个技能应拥有其场景，那是一个路径查找替换操作；YAML 格式不变。
- **重命名内部 Python 包**（`drill` → `evals`）。目录是 `evals/`（面向用户）；Python 包保留其 `drill` 名称以保持 diff 小。`evals/README.md` 中有简短说明。
- **Drill 仓库归档。** 此 PR 不触碰 `obra/drill`。合并后，drill 仓库手动归档（GitHub 上只读，README 指针指向 `obra/superpowers/evals/`）。
- **将 `tests/claude-code/analyze-token-usage.py` 提升到 `evals/bin/`。** 有用的工具，非测试代码。可稍后移动；此 PR 不需要。

## 分支

从 `dev` 分出为 `f/evals-lift`。此工作独立于开放的 `f/cross-platform` PR——除了可能的 `README.md` 没有共享文件变更，后者足够小，可在合并时冲突解决。

## 移动后的架构

```
superpowers/
  evals/                              ← 新增（完整 drill 副本）
    pyproject.toml                    (Python 3.11, uv-managed)
    uv.lock
    .gitignore                        (drill 自己的；results/, .venv/, .env)
    README.md                         (原 drill 的 README；安装说明已更新)
    CLAUDE.md                         (原 drill 的 CLAUDE.md；路径已更新)
    docs/
      design.md                       (drill 的设计——逐字保留，从此规格交叉链接)
      manual-testing.md
      pressure-and-red-testing.md
    drill/                            (Python 包；名称保留；cli, engine, actor, verifier 等)
    backends/                         (claude-*.yaml, codex.yaml, gemini.yaml)
    scenarios/                        (32+ YAML 场景)
    setup_helpers/                    (15 个 Python 辅助；create_base_repo, sdd_*, spec_*, worktree 等)
    fixtures/                         (template-repo, sdd-go-fractals, sdd-svelte-todo)
    prompts/                          (actor.md, verifier.md)
    bin/                              (断言辅助脚本：tool-called, tool-count 等)
    tests/                            (drill 自己的 pytest 套件)

  tests/                              ← 默认保留 bash 测试
    brainstorm-server/                ← 保留（brainstorm-server JS 代码的 node 测试）
    opencode/                         ← 保留（插件加载测试）
    codex-plugin-sync/                ← 保留（同步验证）
    claude-code/                      ← 大部分保留——见删除门控
    explicit-skill-requests/          ← 除非验证替换否则保留
    skill-triggering/                 ← 除非验证替换否则保留
    subagent-driven-dev/              ← 除非验证替换否则保留

  docs/
    testing.md                        ← 已更新（拆分为"Plugin tests" + "Skill behavior evals"）
    superpowers/
      specs/
        2026-05-06-lift-drill-into-evals-design.md   ← 此规格

  README.md                           ← 小的 Contributing 章节指针指向 evals/
  CLAUDE.md                           ← 一行"Eval harness lives at evals/"指针
```

此 PR 后 `tests/` 和 `evals/` 目录服务于明显不同的角色：

- **`tests/`** —— 插件的非 LLM 代码工作吗？brainstorm-server JS 代码、OpenCode 插件加载、codex-plugin-sync 同步验证的单元和集成测试。Bash + node + python。
- **`evals/`** —— 代理在真实 LLM 会话上行为正确吗？带 actor + verifier 的 Drill 场景。仅 Python，运行真实 tmux 会话。

## 删除门控（每个 bash 测试）

一个 bash 测试*仅当*一个 drill 场景可验证地覆盖它做出的每个断言时才被删除。实现计划逐文件记录此验证：读取 bash 测试、列出其检查、找到 drill 场景、确认每个检查有匹配的 `verify.assertions` 或 `verify.criteria` 条目。如果即使一个检查缺失，选项是要么扩展 drill 场景要么保留 bash 测试。默认保留。

**暂定覆盖图**（基于提交消息；删除前需要逐文件验证）：

| Bash 测试 | 声称的 drill 替代 | 覆盖状态 |
|-----------|---------------------------|-----------------|
| `tests/skill-triggering/prompts/*`（6 个 prompt 文件） | `triggering-*.yaml`（6 个场景） | 候选——删除前逐 prompt 验证 |
| `tests/skill-triggering/run-test.sh`、`run-all.sh` | n/a（运行器，非测试） | **保留**——运行器脚本 |
| `tests/explicit-skill-requests/prompts/please-use-brainstorming.txt` | 需要验证——drill 尚无明显的对应物 | 可能**保留**，除非添加 drill 场景 |
| `tests/explicit-skill-requests/prompts/use-systematic-debugging.txt` | 需要验证——drill 尚无明显的对应物 | 可能**保留**，除非添加 drill 场景 |
| `tests/explicit-skill-requests/run-claude-describes-sdd.sh` | 部分对应 → `mid-conversation-skill-invocation.yaml` | 候选——逐脚本验证 |
| `tests/explicit-skill-requests/run-haiku-test.sh` | 无 drill 场景覆盖 Haiku 特定行为 | **保留** |
| `tests/explicit-skill-requests/run-multiturn-test.sh`、`run-extended-multiturn-test.sh` | 无 drill 场景覆盖多轮积累 | **保留**，除非添加 drill 场景 |
| `tests/explicit-skill-requests/run-test.sh`、`run-all.sh` | n/a（运行器） | **保留** |
| `tests/subagent-driven-dev/go-fractals/`、`tests/subagent-driven-dev/svelte-todo/` | `sdd-go-fractals.yaml`、`sdd-svelte-todo.yaml` | 候选——删除前验证（这些包括关于测试套件通过的真实断言） |
| `tests/claude-code/test-document-review-system.sh` | `spec-reviewer-catches-planted-flaws.yaml` | 候选——删除前验证 |
| `tests/claude-code/test-requesting-code-review.sh` | `code-review-catches-planted-bugs.yaml` | 候选——删除前验证 |
| `tests/claude-code/test-subagent-driven-development-integration.sh` | `sdd-rejects-extra-features.yaml`（YAGNI 子集） | **部分**——bash 测试还断言 ≥3 次提交 / `npm test` 通过 / 运行 `analyze-token-usage.py`。Drill 场景断言 forbidden-exports + reviewer-as-gate。大多不交集——几乎肯定**保留 + 扩展 drill 场景**。 |
| `tests/claude-code/test-subagent-driven-development.sh` | 元/文档测试（要求代理*描述* SDD）；无 drill 场景覆盖描述测试 | **保留**，除非添加 drill 场景 |
| `tests/claude-code/test-worktree-native-preference.sh` | `worktree-creation-under-pressure.yaml` | 候选——删除前验证 |
| `tests/claude-code/test-helpers.sh`、`run-skill-tests.sh`、`analyze-token-usage.py` | n/a（工具，非测试） | **保留**——库/工具 |

## 验证协议（子代理门控）

实现计划中的每个变更在提交前由独立子代理交叉检查。

| 变更类别 | 子代理验证 |
|----------------|----------------------|
| 每个 bash 测试删除 | 调度子代理，带：(a) bash 测试文件内容，(b) 候选 drill 场景 YAML，(c) prompt：*"列出 bash 测试做出的每个断言。列出 drill 场景中的每个 verify 条目。为每个 bash 断言找到匹配的 drill 检查或报告为未匹配。输出逐断言表。"*子代理的输出是门控——仅当每个 bash 断言有匹配时才删除。 |
| 初始 `evals/` 副本 | 子代理验证：(a) 复制的 drill SHA 记录在提升提交消息中以便来源可审计；(b)**逐文件 SHA-256 校验和**匹配 drill 仓库的每个文件（不仅是文件计数）；(c) 排除路径（`.git/`、`.venv/`、`results/`、`.env`、`__pycache__/`、`*.egg-info/`、任何 `.private-journal/`）不存在于 `evals/`；(d) 所有后端 YAML 引用移动后存在的路径；(e) `pyproject.toml`、`uv.lock`、`.gitignore` 完整。 |
| Drill 自己的 pytest 套件 | 子代理在路径默认变更后运行 `cd evals && uv run pytest`。Drill 附带自己的 pytest 套件在 `evals/tests/`，包括 `test_backend.py`，它行使 `SUPERPOWERS_ROOT` 环境变量行为——这些测试必须更新以匹配辅助并继续通过。 |
| 删除后的引用清理 | 子代理在整个 superpowers 树中 grep（排除 `node_modules/`、`.venv/` 和 `evals/`）查找已删除 bash 测试路径的引用。搜索目标：`docs/`、`docs/superpowers/plans/`、`RELEASE-NOTES.md`、`CLAUDE.md`、`GEMINI.md`、`AGENTS.md`、`README.md`、`.github/`、`scripts/`、`.opencode/INSTALL.md`、`.codex-plugin/INSTALL.md`、`lefthook.yml`。任何命中要么更新要么浮出未发现的依赖。 |
| 路径默认变更（`SUPERPOWERS_ROOT` 默认） | 子代理在路径变更后运行至少一个便宜的 drill 场景（例如 `triggering-test-driven-development`）并确认仍通过。真实验证，不仅是代码审查。 |
| 最终 PR 前对抗审查 | 两个并行子代理，"找到最多合法问题者得 5 分"框架——与跨平台 PR 上使用的相同协议。验证源代码和行为。 |

每个子代理任务在实现计划中有自己的条目，带显式输入和通过标准。子代理的输出在相关提交消息中摘要（"Subagent verification: …"）以便轨迹可审计。

## 具体路径/配置编辑

**在编写此规格之前已验证。**`drill/cli.py` 定义 `PROJECT_ROOT = Path(__file__).parent.parent`。移动后，`cli.py` 位于 `evals/drill/cli.py`，因此 `PROJECT_ROOT` 解析为 `evals/`，`PROJECT_ROOT.parent` 解析为 superpowers 仓库根。这就是 `SUPERPOWERS_ROOT` 默认应取的值。

**YAML 替换审计。**仅四个 `claude*.yaml` 后端配置在 `args` 中插入 `${SUPERPOWERS_ROOT}`（用于 `--plugin-dir` 标志）；`codex.yaml` 和 `gemini.yaml` 仅在 `required_env` 中列出 `SUPERPOWERS_ROOT`（被 `engine.py:233` / `setup.py:25` 的 `os.environ["SUPERPOWERS_ROOT"]` 查找在 pre/post-run 钩子中消费）。辅助的 `os.environ` 修改覆盖两个代码路径。

| 文件 | 当前 | 之后 |
|------|---------|-------|
| `drill/cli.py` | 模块导入时 `load_dotenv(PROJECT_ROOT / ".env")`；无关于 `SUPERPOWERS_ROOT` | `load_dotenv` 之后，调用新辅助 `_set_superpowers_root_default()`，仅在未已设置时将 `os.environ["SUPERPOWERS_ROOT"]` 设为 `str(PROJECT_ROOT.parent)`。顺序：`load_dotenv` → 设置默认 → click 组定义。 |
| `drill/engine.py:233`、`drill/setup.py:25` | 直接 `os.environ["SUPERPOWERS_ROOT"]` 访问（未设置时 KeyError） | 不变。CLI 启动钩子保证环境变量在 engine/setup 执行时已设置。 |
| `backends/claude*.yaml`（5 个文件） | `${SUPERPOWERS_ROOT}` 在 `args` 中为 `--plugin-dir` 替换 | 不变。YAML 替换在后端加载时读取 `os.environ`，这在 CLI 启动之后。 |
| `backends/codex.yaml`、`backends/gemini.yaml` | `SUPERPOWERS_ROOT` 仅在 `required_env` 中 | 从 `required_env` 移除（辅助提供它）。`claude*.yaml` 保留 `required_env` 以向后兼容（环境变量仍作为覆盖工作）。 |
| `evals/tests/test_backend.py` | 测试断言 `SUPERPOWERS_ROOT` 在 `required_env` 列表中，加上路径解析测试 | 更新测试以匹配新合同：辅助提供的默认值、环境覆盖仍工作、`required_env` 不再是 codex/gemini 所需。 |
| `evals/README.md` | "export SUPERPOWERS_ROOT=/path/to/superpowers" | 移除 export 行；注意环境变量自动默认为 `evals/` 的父目录；提及唯一需要的设置是 `ANTHROPIC_API_KEY`（或 `OPENAI_API_KEY` / Gemini 认证）。 |
| `evals/CLAUDE.md` | 同上 | 同上 |
| `evals/.gitignore` | drill 的现有模式（`results/`、`.venv/`、`__pycache__/`、`.env`、`*.pyc`、`*.egg-info/`、`dist/`、`build/`、`.claude/`） | 逐字复制。模式相对于文件位置，因此在 `evals/` 下正确应用。 |
| `evals/lefthook.yml` | drill 附带 `lefthook.yml` 定义 `pre-commit: uv run ruff check && uv run ty check` | 移到 `evals/lefthook.yml`。要么 (a) 在 superpowers 根安装 lefthook 并让它联邦到 `evals/lefthook.yml`，要么 (b) 文档说明贡献者手动运行 `cd evals && lefthook run pre-commit`。**实现中的决策：为简单起见选项 (b)**——superpowers 顶层工作流不变。 |

`.env` 放置：保留 `evals/.env`（gitignored）。贡献者从那里 source 它或在 shell 环境中设置 `ANTHROPIC_API_KEY`。

**需要小添加的顶层 superpowers 文件：**

- `superpowers/.gitignore`：添加 `evals/results/`、`evals/.venv/`、`evals/.env`（双保险；evals/.gitignore 已在本地覆盖这些）。
- `superpowers/CLAUDE.md`：添加一行指针"Eval harness lives at `evals/`——见 `evals/README.md`"以便代理发现它。
- `superpowers/docs/testing.md`：拆分为"## Plugin tests"（现有 tests/ 内容，修剪已删除测试引用）和"## Skill behavior evals"（一段摘要 + 指针到 `evals/`）。
- `superpowers/README.md`：在 Contributing 章节中添加一行指向 `evals/` 进行技能行为测试。

## 迁移顺序

每个步骤是一个单独提交（或小组合提交）。Step 2 是最大的单次提交（逐字 drill 副本）；后续步骤小且原子。

```
1. 从 `dev` 分出 (f/evals-lift)

2. 将 drill 仓库复制到 evals/（单次提交，易于回退）
   ├─ 记录复制时的 drill SHA → 提交消息
   ├─ 使用 `rsync -a --exclude=.git --exclude=.venv --exclude=results
   │  --exclude=.env --exclude=__pycache__ --exclude='*.egg-info'
   │  --exclude=.private-journal /path/to/drill/ evals/`
   │  （选择 rsync 而非 `cp -r` 以显式排除；用
   │  `find evals -name '.git' -type d` 验证返回空）
   ├─ 子代理门控：每个非排除文件的逐文件 SHA-256 校验和匹配 drill 仓库；
   │  排除路径不存在于 evals/
   └─ 冒烟检查：`cd evals && uv sync` 成功（仅证明安装；
      非行为测试）

3. 更新路径默认
   ├─ 向 drill/cli.py 添加 _set_superpowers_root_default() 辅助
   ├─ 在 load_dotenv 之后、click 组定义之前接线
   ├─ 更新 evals/README.md 和 evals/CLAUDE.md（移除 SUPERPOWERS_ROOT 安装步骤）
   ├─ 从 codex.yaml/gemini.yaml 的 required_env 中移除 SUPERPOWERS_ROOT
   │  （在 claude*.yaml 中保留作为覆盖）
   └─ 更新 evals/tests/test_backend.py 以匹配新合同

4. 从新位置验证（两个检查）
   ├─ 运行 drill 自己的 pytest：`cd evals && uv run pytest`——必须通过
   └─ 运行便宜 drill 场景：`cd evals && uv run drill run
      triggering-test-driven-development -b claude`——必须通过。
      真实行为验证，不仅是代码审查。

5. Bash 测试删除阶段——逐文件带子代理门控
   对候选删除列表中的每个文件：
   a. 子代理比较 bash 测试断言与 drill 场景 verify 块
   b. 通过标准：每个 bash 断言有匹配的 drill 检查
   c. 如果通过 → 删除 bash 测试文件（每个文件或每个连贯组一次提交）
   d. 如果失败 → 要么扩展 drill 场景（单独提交 + 验证）要么
      保留 bash 测试（无提交）

6. 陈旧引用清理
   ├─ 子代理在 superpowers 树中 grep（排除 node_modules/、.venv/、
   │  evals/）查找已删除文件路径
   ├─ 搜索目标：docs/、docs/superpowers/plans/、RELEASE-NOTES.md、
   │  CLAUDE.md、GEMINI.md、AGENTS.md、README.md、.github/、scripts/、
   │  .opencode/INSTALL.md、.codex-plugin/INSTALL.md、lefthook.yml
   ├─ 更新活跃引用（例如 docs/testing.md、README.md 安装）
   └─ docs/superpowers/plans/*.md 和
      RELEASE-NOTES.md 中的历史引用被保留并带简短注释
      ("(test removed; behavior covered by drill scenario X)") 而非
      重写——这些是日期工件，非活文档。

7. 顶层文档
   ├─ docs/testing.md 拆分
   ├─ CLAUDE.md 指针
   └─ README.md Contributing 章节

8. 重新运行冒烟检查（回归门控）
   ├─ `cd evals && uv run pytest`
   └─ `cd evals && uv run drill run triggering-test-driven-development -b claude`

9. 最终对抗审查
   └─ 两个并行子代理，完整 diff，"找到最多合法问题者得 5 分"框架。推送前解决发现。

10. 推送分支 + 对 dev 开 PR
    └─ PR 描述包括：复制时固定的 drill SHA、归档行动项
       （"合并后：归档 obra/drill，添加 README 指针到
       obra/superpowers/evals/"）、逐删除文件覆盖收据。
```

## 验证（实现后）

实现计划必须显示：

- step 2 后所有非排除 drill 源文件存在于 `evals/`（子代理**逐文件 SHA-256 校验和 diff** vs `obra/drill@<recorded-sha>`）。
- 排除路径（`.git/`、`.venv/`、`results/`、`.env`、`__pycache__/`、`*.egg-info/`、`.private-journal/`）不存在于 `evals/`。
- step-2 提交消息记录 drill 源 SHA。
- `cd evals && uv sync` 在未设置 `SUPERPOWERS_ROOT` 时成功。
- `cd evals && uv run pytest` 通过（drill 自己的 pytest 套件）。
- `cd evals && uv run drill list` 返回与独立 drill 仓库在记录 SHA 处相同的场景计数。
- `cd evals && uv run drill run triggering-test-driven-development -b claude` 通过（证明路径默认端到端工作）。
- 对每个删除的 bash 测试：提交消息中的子代理验证表显示每个断言映射到 drill 检查。
- Grep 已删除文件路径在活跃 superpowers 文档中返回零命中（step 6 后）；`docs/superpowers/plans/*.md` 和 `RELEASE-NOTES.md` 中的历史引用被注释，非重写。
- `docs/testing.md` 同时有"Plugin tests"和"Skill behavior evals"章节。
- drill 仓库的历史未触碰；`obra/drill` 不受此 PR 影响。
- PR 正文命名合并后归档 `obra/drill` 的行动项。

## 开放问题

无。所有澄清决策已做出：

| 问题 | 决策 |
|----------|----------|
| drill 在 superpowers 中的位置？ | `evals/`（从 drill 重命名）；独立仓库作为单独步骤归档 |
| 冗余 bash 测试的命运？ | 逐文件删除带子代理覆盖验证；默认保留 |
| 场景布局？ | 集中在 `evals/scenarios/` |
| Python 工具链放置？ | 自包含在 `evals/` |
| CI 集成？ | 此 PR 仅手动；文档化未来路径 |
| 迁移机制？ | 纯复制；drill 仓库的历史保留在归档仓库中，非树内 |
| 内部 Python 包名称？ | 保留为 `drill`（目录是 `evals/`） |
| 分支策略？ | 独立于 `dev`（不堆叠在 `f/cross-platform` 上） |
