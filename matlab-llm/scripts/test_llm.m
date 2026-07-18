% test_llm.m - 验证 MATLAB 调用大模型（OpenAI 兼容 API 示例）
% 使用方法：
%   1. 把 ApiKey 换成你自己的密钥（获取地址见各平台控制台）
%   2. 按所选平台修改 Endpoint 和 ModelName（参考值见注释）
%   3. 重启 MATLAB 后运行: test_llm
%
% 安全提示：含密钥的文件不要分享、不要提交到 git！

% 注意：参数名是 BaseURL 和 APIKey（旧版文档中的 Endpoint/ApiKey 已废弃）
% ===== 按平台修改以下三项 =====
apiKey    = "sk-在这里粘贴你的API密钥";
endpoint  = "https://api.deepseek.com/v1";   % DeepSeek
% endpoint  = "https://api.moonshot.cn/v1";  % Kimi (Moonshot)
% endpoint  = "https://api.openai.com/v1";   % OpenAI 官方
modelName = "deepseek-chat";
% modelName = "kimi-k2-0711-preview";        % Kimi
% modelName = "gpt-4o-mini";                 % OpenAI
% ==============================

chat = openAIChat("You are a helpful MATLAB assistant.", ...
    BaseURL=endpoint, ...
    APIKey=apiKey, ...
    ModelName=modelName);

fprintf("正在向 %s 发送请求...\n", endpoint);

txt = generate(chat, "用一句话解释 MATLAB 中的 bsxfun 是做什么的");

fprintf("\n=== AI 回复 ===\n%s\n", txt);
