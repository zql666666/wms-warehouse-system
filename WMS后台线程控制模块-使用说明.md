# WMS 后台线程控制模块 · 使用说明

> 一句话：**在网页报表上，像 WCS 那样逐行控制“线程”的开关**——每一行对应一个真实的 Windows 进程（CMD），点“启动”就拉起进程，点“停止”就杀掉整棵进程树。

---

## 1. 功能总览

| 能力 | 说明 |
|---|---|
| 报表式控制 | 每行一个线程：状态、PID、运行次数、开始时间、最近执行信息一目了然 |
| 真实进程管控 | 启动=创建 `cmd.exe` 子进程；停止=`taskkill /F /T` 杀掉整棵树（不漏孤儿） |
| 两种类型 | **While（循环执行）**：常驻循环进程；**Timer（定时执行）**：按间隔周期重拉，执行次数=实际完成轮数 |
| 自定义进程 | 支持填 `execCmd` 接入你自己的命令（见第 5 节） |
| 增删改查 | 新增 / 编辑 / 删除 / 恢复（逻辑删除可恢复）线程配置 |
| 运行日志 | 每个线程的输出重定向到 `logs/<jobKey>.log`，报表底部可看 |
| 状态自愈 | 服务启动时 `reconcile()` 对账，清掉“僵尸 RUNNING”状态 |
| 权限适配 | 可接入 RuoYi 自带 Spring Security / JWT / RBAC（见第 7 节） |

---

## 2. 目录结构（关键文件）

```
wms-module/
├─ start-all.bat          # 一键启动整栈（双击即可）
├─ stop-all.bat           # 一键停止整栈
├─ scripts/               # 启动辅助脚本
│  ├─ start-frontend.bat  # 单独启动前端
│  ├─ check-port.ps1      # TCP 端口探测（比 netstat 可靠）
│  ├─ wait-ports.ps1      # 批量等待端口就绪
│  ├─ kill-ports.ps1      # 清理占用端口的进程
│  ├─ rebuild-bat.py      # UTF-8 母版 -> GBK 成品构建器
│  └─ *.utf8.bat          # 可维护的 UTF-8 母版
├─ WMS后台线程控制表设计说明书.docx   # 数据库设计文档
│
└─ RuoYi-Cloud-master/RuoYi-Cloud-master/
   ├─ ruoyi-modules/ruoyi-wms/
   │  ├─ sql/wms_thread_job.sql       # 建表 + 升级 SQL（含 interval_seconds）
   │  └─ src/main/java/com/ruoyi/wms/
   │     ├─ domain/ThreadJob.java      # 实体（含 intervalSeconds）
   │     ├─ domain/ThreadLog.java      # 运行日志实体
   │     ├─ config/JobManager.java     # 核心：进程管理 + Timer/While 分叉
   │     ├─ controller/ThreadJobController.java
   │     └─ mapper/ThreadJobMapper.java
   └─ RuoYi-Cloud-Vue3/src/
      ├─ views/wms/thread/index.vue    # 报表式控制页面
      └─ api/wms/thread.js             # 前端接口
```

> 代码改动均落在 **RuoYi 集成版**（`ruoyi-modules/ruoyi-wms`），这是 `start-all.bat` 实际启动的模块。早期独立原型 `wms-module/wms-module`（旧目录）未同步，若仍在使用请告知。

---

## 3. 数据库

新增 **两张表**（已写入 `wms_thread_job.sql`，并整理进《WMS后台线程控制表设计说明书》）：

- **`wms_thread_job`**：线程主表。字段含 `job_key`（唯一标识）、`job_name`、`job_type`（`While`/`Timer`）、`exec_cmd`、`interval_seconds`（仅 Timer 用）、`enabled`、`status`、`pid`、`run_count`、`start_count`、`error_count`、`start_time`、`stop_time`、`last_run_time`、`last_info`、`remark` 等。
- **`wms_thread_log`**：线程操作/运行日志表（启动、停止、异常、修改等事件流水）。

**接入时务必先建表**（若库里已有旧表，只缺新增列，跑升级 SQL）：
```sql
-- 建表见 wms_thread_job.sql；若仅缺字段，执行：
ALTER TABLE wms_thread_job ADD COLUMN interval_seconds int DEFAULT NULL
  COMMENT '定时执行间隔（秒），仅 Timer 类型有效';
```

---

## 4. Timer 与 While 的区别（已做真·分叉）

| | While（循环执行） | Timer（定时执行） |
|---|---|---|
| 行为 | 拉起一个**常驻**进程（内置脚本无限心跳） | **周期执行**：拉起→跑完→记一次→睡 N 秒→再拉 |
| 进程 | 一直存活，停止才杀 | 每次执行都是一次性进程，间隔期不占进程 |
| 执行次数 | 由心跳兜底（不精确） | = **实际完成轮数**（精确） |
| 间隔字段 | 不需要 | 必填，默认 30 秒，上限 24 小时 |
| 适用 | 服务器、长循环任务 | 定时批处理、周期任务 |

> 前端“新增线程”里选 **Timer** 会多出“执行间隔(秒)”输入框，报表也有“间隔”列。

---

## 5. 自定义进程（execCmd）接入要求

新增/编辑线程时，`execCmd` 可填你自己的命令，经 `cmd.exe /c "<命令>"` 执行。

**校验规则**
- `job_key`：仅允许字母、数字、`_`、`-`，长度 1–64，**全局唯一**
- `job_name`：必填
- `exec_cmd`：可空（空=内置心跳）；非空最多 500 字符

**命令写法**
- 必须是合法 Windows 命令行；外部程序写绝对路径或确保在 PATH 内
- 支持占位符：`{jobKey}`、`{jobName}` 自动替换（例：`python D:\wms\{jobKey}.py`）
- 工作目录 = 模块运行目录；输出重定向到 `logs/<jobKey>.log`

**⚠️ 三个坑**
1. **While 类型必须“常驻”**：命令要自己阻塞/循环（如服务端、死循环、`ping -n 9999`）。跑完就退会被判“异常退出”，状态回 STOPPED 且异常计数 +1。
2. **Timer 类型命令要“跑完就退出”**：填了死循环就永远到不了间隔，应改用 While。
3. **别用 `start` / `cmd /k` 等“脱离”写法**：停止时从 cmd PID 往下杀整棵树；一旦用 `start` 把子进程独立出去，树杀不到会留孤儿进程。让命令**前台阻塞运行**最干净。

---

## 6. 一键启动 / 停止

### 启动
双击 **`start-all.bat`**（编码必须为 GBK/ANSI，勿改 UTF-8）。它会按序：
```
MySQL → Redis → Nacos → (Gateway / Auth / System / WMS 并行) → Vue3
```
- 自带**环境自检**（JDK/Maven/Node/目录）、**幂等跳过**（已监听的端口不重复启动）、**端口健康检查**（真实 TCP 探测，非 netstat）、每个服务独立窗口看日志。
- 启动完访问：`http://localhost:8081`（前端）、`http://localhost:8080`（网关）、`http://localhost:8848/nacos`（Nacos 控制台）。
- 登录后，用左侧菜单 **“多线程测试”** 进入线程控制报表页。

### 停止
双击 **`stop-all.bat`**：先调后端 `stopAll` 优雅停线程，再关闭各服务窗口，并按端口兜底清理残留进程。

> 冷启动时 Maven 会下载依赖，某个窗口卡在 “Downloading” 属正常。若某服务没起来，切到它的窗口看日志。

---

## 7. 权限适配（RuoYi 自带 RBAC）

功能已设计为可直接接入 RuoYi Cloud 的 Spring Security + JWT + 角色权限体系，无需自造轮子：

- **后端**：在 `ThreadJobController` 的方法上加 `@PreAuthorize("@ss.hasPerm('wms:thread:list')")` 之类注解，权限字符串登记到 `sys_menu` 表即可。
- **前端**：报表页按钮用 `v-hasPerm="['wms:thread:start']"` 控制显隐；菜单在 `sys_menu` 里配，父级挂到“系统监控/业务工具”下。
- **建议权限点**：`wms:thread:list` / `:start` / `:stop` / `:startAll` / `:stopAll` / `:add` / `:edit` / `:remove` / `:restore`。

> 当前开发环境未强制登录（操作人固定为 `system`），接入正式权限时再开启注解即可。

---

## 8. 注意事项 / 排错

| 现象 | 原因 / 处理 |
|---|---|
| WMS 启动报 `Unknown column 'interval_seconds'` | 没跑第 3 节的 ALTER，先加字段 |
| 自定义命令一启动就变 STOPPED | 命令是“一次性”却用了 While 类型；或命令报错退出 |
| 界面显示已停止但进程还在 | 用了 `start`/`cmd /k`；改用前台阻塞 |
| 点停止后进程树没干净 | 确认命令未用 `start` 脱离；后端用 `taskkill /F /T` 兜底 |
| 端口被占导致前端打开白屏 | 重新跑 `stop-all.bat` 清理，或脚本启动前会自动 `kill-ports` |

---

## 9. 附：设计文档
- `WMS后台线程控制表设计说明书.docx`：按《WMS数据库设计说明书》格式编写，含两张新表的字段定义、索引、说明。
- 如需把 `interval_seconds` 列同步补进该说明书，可随时让我加。
