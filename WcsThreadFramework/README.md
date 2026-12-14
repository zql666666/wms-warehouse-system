# WCS 线程控制框架（C#）

> 参照《WCS线程.docx》整理出的**同构线程框架**与**按线程名控制**的入口。
> 这是一套**本地脚手架**：把你们真实的小车 / 提升机 / PLC / Redis 逻辑填进对应线程类即可。

---

## 一、重要边界（先读）

文档里的那些线程，是**你们服务器上 C# 写的、跑在 WCS 进程内部的线程**。
**任何外部系统（包括 Java 的 WMS、本机上的其它程序）都无法直接启停另一个进程内部的线程。**

本框架能做的，是**在“同一个程序里”**托管这些线程：用 `WorkerHost` 按名字统一启停/查状态，并暴露一个按名字调用的 HTTP 接口。

所以接入真实系统的**前提**是：把这些 `Worker` 类**嵌进你们的 WCS 程序**，或让 WCS 引用本框架的 `WorkerHost` 控制面——而不是去遥控一台远端服务器上的陌生进程。

---

## 二、架构对照（与文档一一对应）

| 文档中的线程 | 框架类名 | 说明 |
|---|---|---|
| 主调度线程（WCS scheduler） | `SchedulerWorker` | 检查任务、分配车辆、规划道路、推进阶段 |
| 快照读取线程（WCS snapshot reader） | `SnapshotReaderWorker` | 读 Redis/WMS 现场状态并回写 |
| 命令发送线程（WCS TCP sender） | `TcpSenderWorker` | 向 PLC 发命令、断线重连 |
| 连接线程（connectThread） | `ConnectWorker` | 接收调度层任务 |
| 处理数据线程（handleJsonThread） | `HandleJsonWorker` | 解析任务、封装成设备类 |
| 任务分发线程（carDispatchThread） | `CarDispatchWorker` | 把任务分发到每台小车队列 |
| 状态读取线程（carStatusThread） | `CarStatusWorker` | 读所有小车状态 |
| 小车任务线程（carThread_1/2/3） | `CarTaskWorker` | 每台小车一个任务线程 |
| 任务分发线程（ElevatorDispatchThread） | `ElevatorDispatchWorker` | 分发到每台提升机队列 |
| 状态读取线程（ElevatorStatusThread） | `ElevatorStatusWorker` | 读所有提升机状态 |
| 提升机任务线程（ElevatorWorker_1） | `ElevatorWorker` | 每台提升机一个任务线程 |
| 扫码枪模块（camera-reader） | `CameraReaderWorker` | 一个线程异步 IO 控所有扫码枪 |

**数据流（生产者-消费者队列）**：
```
Scheduler → schedulerOut → connectThread → connectOut
  → handleJsonThread → parsed → carDispatchThread ─┬─ carThread_1/2/3（各自队列）
                                                  └─（非小车任务）→ elevIn
                                                      → ElevatorDispatchThread → ElevatorWorker_1
```

---

## 三、运行步骤

```bash
cd WcsThreadFramework
dotnet build -c Release
bin/Release/net9.0/WcsThreadFramework.exe          # 控制台交互
bin/Release/net9.0/WcsThreadFramework.exe --http   # 额外开启 HTTP 控制接口(:8082)
```

控制台命令：`status` / `start <名字>` / `stop <名字>` / `startall` / `stopall` / `exit`

HTTP 接口（名字即线程名）：
- `GET /api/workers`           列出全部线程状态
- `GET /api/start?name=xxx`    启动某线程
- `GET /api/stop?name=xxx`     停止某线程
- `GET /api/startall` / `/api/stopall`

> 首次用 HTTP 需管理员执行一次：
> `netsh http add urlacl url=http://localhost:8082/ user=Everyone`

---

## 四、把真实逻辑填进去（改造点）

每个 `Worker` 类的 `RunAsync(CancellationToken ct)` 里现在是 `Logger.Log(...)` 占位。
把注释处的“真实逻辑”替换成你们的代码即可，例如：
- `TcpSenderWorker`：用 `Socket`/`TcpClient` 连 PLC，发命令，断线重连；
- `SnapshotReaderWorker`：连 Redis（`StackExchange.Redis`）读现场状态；
- `CarTaskWorker`：按 `DeviceTask.Payload` 驱动这台四向车取/放货；
- `CameraReaderWorker`：用 `async` 轮询扫码枪串口/网口。

**线程启停由基类负责**（CancellationToken 干净退出），你只需在循环里尊重 `ct` 即可，不必自己写停止逻辑。

---

## 五、与现有 Java 报表的关系

- 本框架是 **C#**，天然管得住 C# 写的小车线程；
- 若想让 Java 的 Vue 报表（或现有 WMS 后台）来“看/控”这些线程，让 `WorkerHost` 的 HTTP 接口成为数据源，前端按名字调 `/api/start`、`/api/stop` 即可——**这正是“只要知道线程名就能控制”的可行落地方式**。
