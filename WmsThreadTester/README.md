# WmsThreadTester — C# 线程控制测试工具

独立测试工具，用来验证“线程控制”概念：**开几个检测线程 + 启停外部进程**，不依赖 Java/RuoYi。
本周先出这个控制台原型（逻辑已实跑验证）；下周若要“报表界面”，再把 WinForms 网格外壳套上，核心逻辑不用改。

## 构建
```bash
cd WmsThreadTester
dotnet build -c Release
```

## 运行
交互模式（手动启停）：
```bash
dotnet run
# 命令: start <key> | stop <key> | startall | stopall | status | add | del <key> | quit
```

演示模式（无交互，跑 N 秒后自动停，便于验证）：
```bash
dotnet run -- --demo 8
```

## 两种“线程”类型
- **Detection（检测线程）**：进程内后台 `Task`，按 `intervalSeconds` 周期执行“检测”。若配了 `command`，每次检测就跑一次该外部命令（如 `ping -n 1 127.0.0.1`）并看退出码；没配就跑内置心跳计数。`RunCount` = 已完成检测次数。
- **Process（常驻进程）**：拉起外部 `cmd` 进程（可常驻）；停止时用 `taskkill /F /T` 杀掉整棵进程树，不漏孤儿。

## 配置
`threads.json`（首次运行自动生成示例）：
```json
[
  { "jobKey": "ping_detect", "jobName": "网关连通性检测", "jobType": "Detection",
    "command": "ping -n 1 127.0.0.1", "intervalSeconds": 3, "enabled": true },
  { "jobKey": "worker_proc", "jobName": "常驻工作进程", "jobType": "Process",
    "command": "", "intervalSeconds": 0, "enabled": true }
]
```
- `command` 支持 `{jobKey}` / `{jobName}` 占位符（Process 类型）。
- 字段对齐原 Java 版 `wms_thread_job` 表，以后接回系统方便。

## 运行时状态（不写盘）
`status` / `pid` / `runCount` / `startCount` / `errorCount` / `startTime` / `lastInfo`。
日志写入 `logs/<jobKey>.log`。

## ⚠️ 注意
- 当前为 **Windows 专属**（用 `cmd.exe` / `taskkill`）。若以后要上 Linux 服务器，进程管理需改成 `sh` + `kill`（同 Java 版面临的跨平台问题）。
- 控制台原样跑即可；无需桌面工作负载。
