# Ego Lite 调用与账号登录

更新：2026-11-26。此文记录本机已实际执行的入口和操作，不代表已经验证视频上传、各平台身份或最终发布。

## 第一次接手

1. 优先读取当前环境中的 `ego-browser` Skill；本机路径为 `C:/Users/31831/.agents/skills/ego-browser/SKILL.md`。按 Skill 执行 `ego-browser skill`，完整阅读当前版本的动态指南，包含结尾 `[ego-browser:skill] end of guide`。以当前 Skill 与动态指南为准，不依赖本文示例猜测未来 API。
2. 本机安装的 Ego Lite 可执行程序为 `C:/Program Files/Citro Labs/ego lite/Application/ego.exe`；2026-11-26 实际可用的命令为 `C:/Program Files/Citro Labs/ego lite/Application/0.6.3.17/ego-browser.exe`。版本路径可能变更，先尝试 PATH 上的 `ego-browser`；若找不到，检查已安装程序、实际版本目录与当前用户 PATH，再使用存在的完整路径。命令未找到不等于程序未安装，不要重复安装。
3. Windows PowerShell 示例：`& 'C:\Program Files\Citro Labs\ego lite\Application\0.6.3.17\ego-browser.exe' skill`。执行 Python/Node 脚本的参数传递以动态指南为准，Windows 含中文或多行脚本时应写 UTF-8 `.mjs` 文件，再用 `ego-browser nodejs -e "await import('file:///.../round.mjs')"` 运行。命令路径及脚本路径需使用本机实际值。

## 选择账号、打开平台

1. 用户要求某个 Ego Lite 账号时，用动态指南的 `profiles()` 读取当前资料列表，按**名称**匹配；只有明确指定账号时才查看/选择对应资料。2026-11-26 曾返回 `Profile 2`、名称 `173大号口播讨论`；这是本机当时的值，后续每次重新查询，禁止把 ID 当作其他机器或新版本的固定值。其他账号也按实际列表匹配，不假设与 Edge ID 相同。
2. 按当前指南创建或恢复当前任务的 TaskSpace；首次创建可指定查到的 `profileId`。记录返回的 TaskSpace ID，不为同一任务或故障重复创建新空间。一个平台使用一个标签页，保留用户已有页面；不要切换到 158 或其他账号。
3. 173 账号当前约定的创作者入口是：
   - 抖音：[创作者中心](https://creator.douyin.com/creator-micro/content/manage?enter_from=publish)
   - 小红书：[创作服务平台](https://creator.xiaohongshu.com/new/home)
   - 快手：[创作者服务平台](https://cp.kuaishou.com/article/publish/video?origin=www.kuaishou.com&source=PROFILE)
   - 哔哩哔哩：[创作中心](https://member.bilibili.com/platform/home)
   - YouTube：[YouTube Studio](https://studio.youtube.com/)，实际使用的频道需另行核对。

   这些是入口，不证明当前账号已登录或上传页可用。根据本次项目配置增减平台；不要打开视频号。其他账号的平台以其配置和实际情况为准。
4. 需要用户登录时，先打开需要的页面并记录成功和失败；按照动态指南调用 `task.handOff()` 交还控制，然后停止操作，告诉用户具体需要在哪些页面登录。登录信息、扫码、验证码和授权由用户直接在官方页面处理，不索要密码或把 Cookie、密钥写入项目。用户完成并明确告知后，按指南在**同一 TaskSpace** 重新取得控制（示例为 `takeOverTaskSpace`，以当前文档为准），检查各页登录状态、实际平台账号和 YouTube 频道。不可将打开网页或浏览器资料名称当成身份验证。
5. 登录无误并收到用户上传指令后，按 `视频上传工作流.md` 从每期“导出”读取文件、逐项填写并验证；停在最终发布、投稿、审核提交、定时发布之前，由用户审核和操作。本次用户明确指定的发布权限高于默认规则。不要把打开平台页面当成上传完成。

## 实际验证

2026-11-26：通过完整程序路径运行 `skill` 与 `profiles()`，发现 Ego Lite 和 `173大号口播讨论` 资料；在该资料创建 TaskSpace 15，成功导航至上述五个平台入口并交还控制给用户登录。小红书重定向到登录页面；其他页面是否登录、账号是否正确、具体上传控件和封面适配均未验证。TaskSpace ID 是本次会话标识，未来可能失效；用户完成登录后按动态指南检查和恢复，不得假设其他项目仍可使用 15。

## 158 大号资料对应关系

用户于 2026-11-27 确认：158 大号对应 Ego Lite 资料列表中显示为“威 郑”的资料（用户称“微证”），也是桌面 158 浏览器快捷方式所对应的账号。当天查询结果的 profileId 为 `Profile 1`；该 ID 是本机当时的值，后续需重新查询资料列表，不能跨设备或版本照搬。通过该 Ego Lite 资料打开该账号的平台，仍应留意平台页面上可见的实际账号信息。用户指定 Ego Lite 时，不使用 Edge 替代。

用户于 2026-11-27 明确确认：158 大号对应的 Instagram 用户名为 `318trinhhuy`。此前称其不是目标账号的信息以本次更正为准；平台账号变更时重新核对。

## 通用运行备注

- Ego Lite 的多个独立页面可以并行，但键盘输入可能串页；需要输入话题时按页面串行处理，并核验话题是否变成平台真实节点。
- 浏览器重启或版本更新后，TaskSpace 可能消失，必须重新查询页面并检查草稿，不能依据上一轮状态重复上传。
- 浏览器通知权限、验证码、手机号验证等浏览器级或人工验证提示出现时，按当前 Skill 交还用户；用户处理后在同一空间恢复。
