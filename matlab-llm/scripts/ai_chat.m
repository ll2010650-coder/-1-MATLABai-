function ai_chat()
%AI_CHAT MATLAB 内的 AI 助手：聊天 + 改代码 + 跑代码 + 查错 一体化
%   在命令行运行 ai_chat，然后输入内容或命令：
%
%     普通文字            和 AI 多轮对话（有记忆）
%     /edit <需求>        让 AI 直接修改当前编辑器中打开的文件，改完自动检测语法错误
%     /run  <需求>        让 AI 生成代码并直接在基础工作区执行（出错自动解释）
%     /check              检测当前编辑器文件的错误和警告
%     /err                让 AI 解释最近一次报错 (lasterror)
%     /clear              清空对话历史
%     /help               显示帮助
%     exit / quit         退出

chat = ai_config();   % 系统提示词在 ai_config 的 openAIChat 构造参数中
msgs = messageHistory;

fprintf("=== MATLAB AI 助手 ===\n");
fprintf("直接输入需求即可，自动识别意图：\n");
fprintf("  · 普通聊天：随便问\n");
fprintf("  · 含「修改/重构/加注释/优化」→ 自动修改当前编辑器文件并查错\n");
fprintf("  · 含「运行/执行/帮我画」→ 自动生成代码并执行\n");
fprintf("  · 含「报错/错误/出错」→ 自动解释最近一次报错\n");
fprintf("  · 输入「退出」结束（静默退出，不消耗 token）\n\n");

while true
    userInput = strtrim(input("你: ", "s"));

    if isempty(userInput)
        continue
    elseif any(strcmpi(userInput, ["exit", "quit", "退出"]))
        break   % 静默退出
    elseif any(strcmpi(userInput, ["clear", "清空"]))
        msgs = messageHistory;
        fprintf("AI: 对话历史已清空。\n\n");
        continue
    end

    switch detectIntent(userInput)
        case "edit"
            doEdit(chat, userInput);
        case "run"
            doRun(chat, userInput);
        case "check"
            doCheck();
        case "err"
            explainError(chat, lasterror); %#ok<LERR>
        otherwise   % "chat" 普通对话
            msgs = addUserMessage(msgs, userInput);
            try
                [txt, completeOutput] = generate(chat, msgs);
                msgs = addResponseMessage(msgs, completeOutput);
                fprintf("AI: %s\n\n", cleanMarkdown(txt));
            catch ME
                fprintf("AI 请求失败: %s\n\n", ME.message);
            end
    end
end
end

% ======================== 意图识别（本地关键词，零 token） ========================
function action = detectIntent(s)
% 兼容旧的斜杠命令
if startsWith(s, "/edit"),   action = "edit";  return, end
if startsWith(s, "/run"),    action = "run";   return, end
if startsWith(s, "/check"),  action = "check"; return, end
if startsWith(s, "/err"),    action = "err";   return, end

hasErr   = contains(s, ["报错", "出错", "为什么错", "错误信息"]);
hasEdit  = contains(s, ["修改", "改一", "帮我改", "重构", "注释", "优化代码", ...
                        "优化一下", "润色", "改写", "整理代码", "格式化"]);
hasRun   = contains(s, ["运行", "执行", "跑一下", "跑一跑", "帮我跑", ...
                        "帮我画", "画出", "画一个", "画一张", "画个"]);
hasCheck = contains(s, ["检查", "检测"]) && contains(s, ["错", "语法", "代码", "文件"]);

le = lasterror; %#ok<LERR>
hasLastErr = ~isempty(le) && isfield(le, "message") && ~isempty(le.message);

if hasErr && hasLastErr
    action = "err";
elseif hasEdit && hasEditorFile()
    action = "edit";
elseif hasRun
    action = "run";
elseif hasCheck && hasEditorFile()
    action = "check";
else
    action = "chat";
end
end

function tf = hasEditorFile()
tf = false;
try
    doc = matlab.desktop.editor.getActive;
    tf = ~isempty(doc) && isfile(doc.Filename);
catch
end
end

% ======================== /edit ========================
function doEdit(chat, instruction)
if strlength(instruction) == 0
    instruction = strtrim(input("修改需求: ", "s"));
end

doc = matlab.desktop.editor.getActive;
if isempty(doc) || ~isfile(doc.Filename)
    fprintf("AI: 编辑器中没有打开的文件，请先打开一个 .m 文件。\n\n");
    return
end

oldCode = doc.Text;
prompt = sprintf([ ...
    "以下是用户 MATLAB 编辑器中当前文件的完整内容。\n" + ...
    "请按需求修改，输出【完整的修改后文件内容】。\n" + ...
    "要求：只输出代码，不要解释，不要加 ``` 代码块标记。\n" + ...
    "若涉及注释，遵守注释规范：逐行中文注释；变量首次出现说明含义、类型与维度；\n" + ...
    "公式符号逐个解释；内置函数说明作用/输入/输出；控制结构说明为什么这样写。\n" + ...
    "修改最小化，保持原有结构和风格。\n\n" + ...
    "===== 文件: %s =====\n%s\n\n===== 修改需求 =====\n%s"], ...
    doc.Filename, oldCode, instruction);

fprintf("AI 正在修改 %s ...\n", doc.Filename);
newCode = stripFences(generate(chat, prompt));

fprintf("\n原文件 %d 行 -> 修改后 %d 行\n", ...
    numel(splitlines(oldCode)), numel(splitlines(newCode)));
if ~confirmApply("确认把修改写入编辑器吗？(y/n): ")
    clipboard("copy", newCode);
    fprintf("已取消。新代码已复制到剪贴板。\n\n");
    return
end

doc.Text = newCode;
doc.save;
fprintf("已写入并保存。\n");

% 改完自动查错，最多让 AI 自动修复 2 轮
for round = 1:2
    errMsg = checkFileErrors(doc.Filename);
    if errMsg == ""
        fprintf("语法检测通过，无错误 ✅\n\n");
        return
    end
    fprintf("检测到语法错误:\n%s\n", errMsg);
    if ~confirmApply("让 AI 自动修复吗？(y/n): ")
        return
    end
    fixPrompt = sprintf([ ...
        "以下 MATLAB 文件有语法错误，请输出修复后的完整文件。\n" + ...
        "只输出代码，不要解释，不要加 ``` 标记。\n\n" + ...
        "===== 错误 =====\n%s\n===== 当前文件 =====\n%s"], ...
        errMsg, doc.Text);
    doc.Text = stripFences(generate(chat, fixPrompt));
    doc.save;
    fprintf("AI 已尝试修复（第 %d 轮）。\n", round);
end
end

% ======================== /run ========================
function doRun(chat, request)
if strlength(request) == 0
    request = strtrim(input("你想让 AI 做什么？: ", "s"));
end

prompt = sprintf([ ...
    "请为以下需求编写可直接运行的 MATLAB 代码。\n" + ...
    "要求：只输出代码，不要解释，不要加 ``` 标记，注释用中文，不要用 input 询问用户。\n\n需求: %s"], ...
    request);

fprintf("AI 正在生成代码...\n");
code = stripFences(generate(chat, prompt));
fprintf("\n===== 生成的代码 =====\n%s\n======================\n\n", code);

if ~confirmApply("确认执行这段代码吗？(y/n): ")
    clipboard("copy", code);
    fprintf("已取消。代码已复制到剪贴板。\n\n");
    return
end

fprintf("===== 开始执行 =====\n");
try
    evalin("base", code);   % 在基础工作区执行，变量得以保留
    fprintf("===== 执行完毕 =====\n\n");
catch ME
    fprintf("===== 执行出错 =====\n%s\n\n", ME.message);
    explainError(chat, ME);   % 出错自动联动 AI 解释
end
end

% ======================== /check ========================
function doCheck()
doc = matlab.desktop.editor.getActive;
if isempty(doc) || ~isfile(doc.Filename)
    fprintf("AI: 编辑器中没有打开的文件。\n\n");
    return
end
doc.save;

errMsg = checkFileErrors(doc.Filename);
if errMsg == ""
    fprintf("语法检测通过 ✅  (%s)\n", doc.Filename);
else
    fprintf("语法错误:\n%s\n", errMsg);
end

% 附带 mlint 代码规范警告（最多显示 5 条）
issues = checkcode(doc.Filename, "-id");
if ~isempty(issues)
    fprintf("另有 %d 条代码建议，前 5 条:\n", numel(issues));
    for k = 1:min(5, numel(issues))
        fprintf("  第 %d 行: %s\n", issues(k).line, issues(k).message);
    end
end
fprintf("\n");
end

% ======================== 工具函数 ========================
function explainError(chat, ME)
if isempty(ME) || (isstruct(ME) && isempty(ME.message))
    fprintf("AI: 没有检测到最近的报错记录。\n\n");
    return
end
stackInfo = "";
for k = 1:numel(ME.stack)
    stackInfo = stackInfo + sprintf("  %s (第 %d 行)\n", ME.stack(k).name, ME.stack(k).line);
end
prompt = sprintf([ ...
    "以下 MATLAB 代码报错了，请用中文解释：\n" + ...
    "1. 错误原因（一句话）\n2. 详细分析\n3. 修复方法（给出修正后的代码）\n\n" + ...
    "错误信息: %s\n错误标识: %s\n调用栈:\n%s"], ...
    ME.message, ME.identifier, stackInfo);
fprintf("AI 正在分析报错...\n\n");
fprintf("=== AI 分析 ===\n%s\n\n", cleanMarkdown(generate(chat, prompt)));
end

function errMsg = checkFileErrors(filename)
% 用 mtree 语法树检测解析错误，返回错误描述（空串表示无错误）
t = mtree(filename, "-file");
nodes = mtfind(t, "Kind", "ERR");
if isempty(nodes)
    errMsg = "";
else
    errMsg = join(strings(nodes), newline);
end
end

function code = stripFences(txt)
% 兜底：剥掉 AI 可能加上的 ```matlab ... ``` 代码块标记
code = regexprep(txt, "^```\w*\s*", "");
code = regexprep(code, "\s*```$", "");
end

function txt = cleanMarkdown(txt)
% 清洗 AI 回复中的 Markdown 语法，使命令行显示为整洁纯文本
txt = regexprep(txt, "\*\*(.+?)\*\*", "$1");                        % **加粗**
txt = regexprep(txt, "(?<![\w*])\*([^*]+?)\*(?![\w*])", "$1");   % *斜体*（避开乘法 a*b）
txt = regexprep(txt, "`([^`]*)`", "$1");                           % `代码`
txt = regexprep(txt, "^#+\s*", "", "lineanchors");                 % # 标题
txt = regexprep(txt, "^\s*[-*_]{3,}\s*\n", "", "lineanchors");    % --- 分隔线
txt = regexprep(txt, "^\s*\|[\s\-:|]+\|\s*$", "", "lineanchors"); % 表格分隔行
txt = regexprep(txt, "^\s*[-*]\s+", "  · ", "lineanchors");       % -/* 列表符换成 ·
txt = strrep(txt, "|", "  ");                                       % 表格竖线转空格
end

function tf = confirmApply(question)
tf = strcmpi(strtrim(input(question, "s")), "y");
end
