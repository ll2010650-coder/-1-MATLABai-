---
name: matlab-llm
description: 在 MATLAB（R2024a 及以上）中接入大语言模型（DeepSeek、Kimi/Moonshot、OpenAI、通义千问、Ollama 本地模型等）。用于以下场景：用户想在 MATLAB 里内置/调用 AI 或大模型、安装配置 MathWorks 官方 "Large Language Models (LLMs) with MATLAB" 附加组件、在 MATLAB 中做 AI 对话/代码生成/函数调用（tool calling）、MATLAB 版本低于 R2025a 没有内置 Copilot 想要替代方案、排查 openAIChat/ollamaChat/generate 等函数的连接报错。
---

# MATLAB 接入大语言模型

MathWorks 官方附加组件 **Large Language Models (LLMs) with MATLAB** 支持 MATLAB **R2024a+**，可在 MATLAB 内调用 OpenAI 兼容 API、Azure OpenAI 和 Ollama 本地模型。R2025a 以下版本没有内置 MATLAB Copilot，本 skill 是标准替代方案。

**版权红线**：该附加组件版权归 MathWorks 所有，严禁把其源码复制进本 skill 或任何公开仓库；一律通过 `git clone` 官方仓库或 MATLAB Add-On Explorer 安装。

## 工作流程

### 1. 确认版本

要求 MATLAB ≥ R2024a。让用户在 MATLAB 命令行运行 `version`，或询问用户。低于 R2024a 则建议升级 MATLAB。

### 2. 安装附加组件

优先运行一键安装脚本（自动克隆到 MATLAB 用户目录并配置 startup.m）：

```bash
bash <skill目录>/scripts/setup_matlab_llm.sh
```

脚本幂等，可重复运行。若失败（如无 git、目录非默认），改为手动方案：

- 手动克隆：`git clone --depth 1 https://github.com/matlab-deep-learning/llms-with-matlab.git` 到 `<userpath>/llms-with-matlab`（Windows 通常是 `~/Documents/MATLAB`）
- 在 `<userpath>/startup.m` 中写入（若文件已存在则追加，不要覆盖）：
  ```matlab
  addpath(genpath(fullfile(userpath, 'llms-with-matlab')));
  ```
- 或在 MATLAB 中：主页 → Add-Ons → 搜索 "Large Language Models (LLMs) with MATLAB" → Install（此方式无需 startup.m）

### 3. 选择模型提供商并获取 API Key

各平台的 Endpoint / ModelName / 密钥获取地址见 [references/providers.md](references/providers.md)。国内用户推荐 DeepSeek 或 Kimi（直连、有赠送额度）；无密钥、想免费本地跑则选 Ollama。

提醒用户：API Key 属于敏感信息，写进脚本后不要分享该文件，也不要提交到 git。

### 4. 生成并运行验证脚本

以 `scripts/test_llm.m` 为模板，复制到用户 MATLAB 目录，按所选平台填入 BaseURL / APIKey / ModelName，然后让用户**重启 MATLAB**（使 startup.m 生效）并运行：

```matlab
test_llm
```

打印出 AI 回复即全链路打通。

### 5. （可选）安装一体化 AI 助手

本 skill 附带经过实战验证的 MATLAB 内 AI 助手：

- `scripts/ai_config.m` — 统一配置（密钥 / BaseURL / ModelName / 系统提示词人设）
- `scripts/ai_chat.m` — 命令行 AI 助手，自然语言意图识别（本地关键词路由，零 token）：
  - 普通文字 → 多轮对话（messageHistory 记忆）
  - 含「修改/重构/注释/优化代码」→ 读取当前编辑器文件、AI 改写、确认后写回编辑器并保存，再用 mtree 自动查错、可自动修复（最多 2 轮）
  - 含「运行/执行/帮我画」→ AI 生成代码，确认后 evalin('base') 执行，出错自动解释
  - 含「报错/出错」→ 解释 lasterror

将两个文件复制到 MATLAB 用户目录，在 `ai_config.m` 中填入密钥即可使用。编辑器集成依赖 `matlab.desktop.editor.getActive`（仅桌面版 MATLAB 有效，MATLAB Online 不支持）。

### 6. 故障排查

| 现象 | 排查 |
|---|---|
| `未识别函数 openAIChat` | 路径未加载：运行 `which openAIChat`；确认 startup.m 已写入且已重启 MATLAB；或手动 `addpath(genpath(...))` |
| `无效的参数名称 'Endpoint'/'ApiKey'` | 新版参数名为 `BaseURL` 和 `APIKey`，替换即可（不同版本参数名有变动，以报错提示的合法名单为准） |
| HTTP 401 / 403 | Key 错误、欠费或无权限；去平台控制台核对 |
| HTTP 404 | Endpoint 写错或 ModelName 不存在，对照 providers.md |
| 连接超时 | 网络无法访问该平台；国内用户换 DeepSeek/Kimi，或检查代理 |
| 流式输出报错 | R2024a/b 部分流式特性要求较新版本，改用普通 `generate` |

### 7. 已验证的 API 注意事项（实战踩坑记录）

- `openAIChat` 的连接参数名是 `BaseURL` 和 `APIKey`，**不是** Endpoint/ApiKey；参数名各版本可能变动，报错时以提示的合法名单为准。
- 多轮对话的正确写法：`[txt, completeOutput] = generate(chat, msgs); msgs = addResponseMessage(msgs, completeOutput);` —— `addResponseMessage` 需要 `generate` 的**第二个返回值**，不能直接传文本。
- `addSystemMessage(msgs, name, content)` 需要三个参数（含说话人 name），主要用于 few-shot；普通系统提示词直接写在 `openAIChat(...)` 构造参数里即可。
- 修改编辑器文件用 `doc = matlab.desktop.editor.getActive; doc.Text = newCode; doc.save;`；语法检测用 `mtree(file,"-file")` + `mtfind(t,"Kind","ERR")`，它比 checkcode 更适合判断纯语法错误。
- R2024b 不支持函数调用结果直接点索引（如 `lasterror.message` 会报错），必须先赋值给变量再取字段。

## 进阶用法速查

- 多轮对话：`msgs = messageHistory; addUserMessage(msgs, "..."); txt = generate(chat, msgs)`
- Tool calling：`f = openAIFunction("函数名", "描述"); f = addParameter(f, ...)`，配合 `generate` 让 AI 调用本地 MATLAB 函数
- 图像生成：`openAIImages`
- 更多官方示例：克隆仓库下的 `examples/` 目录和 `doc/` 文档
