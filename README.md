# ai-tools

个人 AI 工具集：skill、脚本、规范文档的 Git 仓库。**本仓库是上游真源**：`flashcard` 与 `deepseek-web-search` 由 `~/agent-env` 通过 `bin/skills-sync.mjs` 按 commit 拉取成 vendored 副本，再软链到 `~/.claude/skills/` 与 `~/.pi/agent/skills/`；改 skill 只改这里，推送后到 agent-env 重新 vendor。`paseo-flow` 只在仓库里，未安装。

## 目录

| 路径 | 内容 |
|---|---|
| `skills/flashcard/SKILL.md` | 闪卡 skill：编排层 + 制卡规范（流程、格式模板、泄底判定、自检） |
| `skills/flashcard/scripts/check-cards.py` | 卡片格式校验器，复刻 obsidian-spaced-repetition parser，纯标准库 |
| `skills/flashcard/scripts/tts-flashcard.sh` | 发音生成（edge-tts 微软 Christopher 美音，失败降级 `say`；输出目录由调用方传入） |
| `skills/deepseek-web-search/SKILL.md` | DeepSeek 搜索 skill：参数、查询操作符、结果解读、限流与计费 |
| `skills/deepseek-web-search/scripts/search.py` | `/v1/tools/search` 客户端，纯标准库，凭证读 `DEEPSEEK_API_KEY` |
| `skills/paseo-flow/SKILL.md` | 主脑编排的全自动多 agent 编码流 skill：主脑设计 → 两个原生 subagent（不同模型）并行调研 → 拆 task units → 规格红队审 unit → Paseo daemon 管 pi worker（worktree 隔离）执行 → 冷评审 subagent 只出 verdict+findings → 有界修复到收敛；含降档路由、agent 定义、paseo 调用模板与踩坑速查 |
| `skills/paseo-flow/agents/*.md` | 五个 Claude 原生 subagent 定义：调研 A/B 路、评审 A/B 路、规格红队（异构模型，`omitClaudeMd`，评审/红队只读） |
| `docs/tts-flashcard.md` | tts 脚本详情（实现、坑、实测记录） |
| `sync.sh` | 只同步 `skills/*/agents/` 到 `~/.claude/agents/<skill>/`；旧的 CC Switch 反向备份逻辑已随 CC Switch 退役失效，待重写 |
| `check-frontmatter.sh` | 校验 `skills/*/SKILL.md` 与 `skills/*/agents/*.md` 的 YAML frontmatter（name/description 存在且可解析） |

## 同步

```bash
./check-frontmatter.sh   # 可选：先校验 frontmatter
```

`flashcard`、`deepseek-web-search` 的发布链路：提交并推送本仓库 → 在 `~/agent-env` 跑 `node bin/skills-sync.mjs <dir>` → `bin/home-sync run`。agent-env 的 doctor 会校验 vendored 副本哈希，直接改副本会 FAIL。

`skills/*/agents/` 由 `./sync.sh` 同步到 `~/.claude/agents/<skill>/`（`sync.sh` 的 CC Switch 备份段已失效，只剩这段有用）；已有目录热加载，新建目录后需重启一次 Claude Code。

`check-frontmatter.sh` 防的是这类事故：`description` 未加引号且含 `冒号+空格`（如 `site:/lang:/after:`）时，YAML 会报
`Nested mappings are not allowed in compact mappings`，pi 加载 skill 时直接把整个文件丢弃（启动时显示 `[Skill conflicts]`）。
解决方法是给值加单引号：`description: '... site:/after: ...'`。
> 注：无 PyYAML 时该校验退化为只检查字段存在，装 `pyyaml` 后可真正解析。

## 外部依赖（不在本仓库）

- 卡片目录：由各 agent 的全局提示词提供（Claude 的 `~/.claude/CLAUDE.md` 里有 `#闪卡` 段），skill 内不写死路径
  - 该目录下另有两份数据侧规范：`记忆卡片方法论.md`（理论层）、`SR插件制卡最佳实践.md`（插件机制层）
- `python3`：校验器，无第三方包
- `uv` + `edge-tts`（联网拉包）：生成 mp3；macOS 自带 `say` / `afconvert` 兜底；`sips` 压缩图片

## 新增 skill

1. 在本仓库新建 `skills/<name>/`（`SKILL.md` + 可选 `scripts/`），跑 `./check-frontmatter.sh` 校验
2. 要安装的话，在 `~/agent-env/shared/skills.lock.json` 加一条 `{"dir":"<name>","id":"the-ultra-nexus/ai-tools:skills/<name>","source":"github","upstream":true,"rev":"main"}`，再跑 `node bin/skills-sync.mjs <name>`
3. 提交本仓库并推送，agent-env 的 `home-sync run` 会把副本软链到两个 agent 的 skills 目录
