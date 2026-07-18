# 模型提供商配置参考

`openAIChat` 连接参数：`BaseURL`、`APIKey`、`ModelName`（旧文档的 Endpoint/ApiKey 已废弃）。

## OpenAI 兼容 API

| 平台 | BaseURL | 常用 ModelName | 密钥获取 | 备注 |
|---|---|---|---|---|
| DeepSeek | `https://api.deepseek.com/v1` | `deepseek-chat` / `deepseek-reasoner` | platform.deepseek.com | 国内直连，新用户送额度；若报错可尝试去掉 `/v1` |
| Kimi (Moonshot) | `https://api.moonshot.cn/v1` | `kimi-k2-0711-preview` / `moonshot-v1-8k` | platform.moonshot.cn | 国内直连 |
| 通义千问 (阿里) | `https://dashscope.aliyuncs.com/compatible-mode/v1` | `qwen-plus` / `qwen-max` | bailian.console.aliyun.com | 国内直连，DashScope 兼容模式 |
| 智谱 GLM | `https://open.bigmodel.cn/api/paas/v4` | `glm-4` / `glm-4-flash` | open.bigmodel.cn | glm-4-flash 免费 |
| OpenAI 官方 | `https://api.openai.com/v1` | `gpt-4o-mini` / `gpt-4o` | platform.openai.com | 需海外网络与付费账号 |

任何其他兼容 OpenAI Chat Completions 协议的 API（如各类中转站）同样适用，只需替换 `BaseURL`。

## Ollama（本地免费，无需密钥）

1. 安装 Ollama：https://ollama.com
2. 拉取模型：`ollama pull qwen2.5`
3. MATLAB 中使用专用函数（不走 openAIChat）：

```matlab
chat = ollamaChat("qwen2.5");
txt = generate(chat, "解释一下 MATLAB 的 ode45");
```

## Azure OpenAI

使用 `azureChat`，需 Azure 部署名与端点，详见官方仓库 `doc/` 文档。

## 安全提醒

- 优先用环境变量存放密钥：`setenv("DEEPSEEK_API_KEY", "sk-...")`，脚本中 `getenv` 读取。
- 含密钥的文件不要提交 git（本 skill 仓库的 .gitignore 已排除常见密钥文件模式）。
