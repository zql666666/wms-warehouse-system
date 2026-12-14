# WmsThreadTester.Web — C# 线程控制「网页报表」测试台

独立的网页版报表界面，复用 `WmsThreadTester` 已验证的核心逻辑（`Job` / `JobManager`），**零改动**。
> 原计划做 WinForms 报表版，但本机 .NET 环境（SDK 9/10）的 NuGet 源里**没有 `windowsdesktop` 负载**（只有 MAUI 相关），WinForms/WPF 装不了也编不了。改用自托管 `HttpListener` 的网页报表，无需任何 GUI 工作负载，双击 exe 即可，且更贴合你们现有的 Web 技术栈。

## 构建
```bash
cd WmsThreadTester.Web
dotnet build -c Release
```

## 运行
```bash
dotnet run
# 或双击 bin/Release/net9.0/WmsThreadTester.Web.exe
```
启动后自动打开浏览器 `http://localhost:8081/`。
- 若提示无法监听：以管理员运行，或先执行
  `netsh http add urlacl url=http://localhost:8081/ user=Everyone`
- 按 Ctrl+C 退出（会先优雅停止所有线程）。

## 界面（报表形式）
- 表格列出每个线程：KEY / NAME / TYPE / STATUS / PID / RUNS / ERR / LAST / START，每 2 秒自动刷新。
- 每行「启动 / 停止 / 删除」；顶部「全部启动 / 全部停止 / ＋新增线程 / 刷新」。
- 点任意行，下方显示该线程的实时运行日志。
- 两种线程类型同控制台版：Detection（进程内周期检测，RunCount=完成次数）、Process（拉起外部 cmd 常驻，停止用 taskkill /F /T 杀树）。

## 接口（与前端解耦，以后可对接）
| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/api/jobs` | 线程列表（含运行时状态） |
| POST | `/api/start?key=` | 启动 |
| POST | `/api/stop?key=` | 停止 |
| POST | `/api/startall` | 全部启动 |
| POST | `/api/stopall` | 全部停止 |
| POST | `/api/add` | 新增（JSON 体） |
| POST | `/api/del?key=` | 删除 |
| GET | `/api/log?key=` | 该线程日志 |

配置 `threads.json`（首次运行自动生成）、日志 `logs/<key>.log`，与控制台版同结构。

## ⚠️ 注意
- 仍是 **Windows 专属**（`cmd` / `taskkill`）；上 Linux 服务器需改 `sh` / `kill`。
- 仍为本地测试工具，未接入 RuoYi；以后要进系统，把 JobManager 包成 ASP.NET Core 暴露同款接口、Gateway 路由即可。
