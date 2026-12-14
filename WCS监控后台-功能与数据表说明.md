# WCS 监控后台 —— 功能与数据表说明

> 依据《WCS后继任务.docx》五大模块补全。数据表**优先复用** ry-cloud 现有表，不足才新建。
> 技术栈：Java RuoYi Cloud 管理后台 + Vue3 前端；C# 现场通信（另见 WcsThreadFramework）。

---

## 一、本次交付了什么

| 模块 | 页面 | 后端 | 数据表 |
|---|---|---|---|
| 1 后台任务监测 | `wms/thread/index.vue`（增强） | ThreadJobController / JobManager | 复用 `wms_thread_job`、`wms_thread_log`，新增 `program_package` 列 |
| 2 设备管理 | `wcs/device/index.vue` | 通用数据网关 + 动作接口 | 新建 6 张设备表 |
| 3 作业任务监控 | `wcs/task/index.vue` | 通用数据网关 + 动作接口 | 新建 2 张，**复用 `main_task`** |
| 4 PLC 段监测 | `wcs/plc/index.vue` | 通用数据网关 + 动作接口 | 新建 `wcs_plc_segment` |
| 5 日志管理 | `wcs/log/index.vue` | 通用数据网关 + 动作接口 | 新建 2 张，**复用 `sys_oper_log`** |
| 6 传输线地图 | `wcs/conveyor/index.vue` | 托盘位置上报接口 + 数据网关 | 新建 `wcs_conveyor_pallet` |

前端入口：总控菜单 → 多线程测试 / 设备管理 / 作业任务监控 / PLC段监测 / 日志管理。

---

## 二、数据表：复用的 vs 新建的

### ✅ 直接复用（没新建）
- **`main_task`** —— 模块三的 WMS 主任务列表，字段（任务号/托盘/类型/状态）已够用，直接以只读页展示。
- **`sys_oper_log`** —— 模块五的"系统日志"，若依自带的访问/操作日志，无需重复造表。
- **`warehouse_zone` / `warehouse`** —— 区域编码、仓库，输送线的"区域编码"可直接引用。
- **`sys_config`** —— 存放提升机楼层控制密码 `wcs.elevator.floor.password`（默认 123456）。

### 🆕 新建（11 张 + 1 列）
| 表 | 用途 | 模块 |
|---|---|---|
| `wms_thread_job.program_package`（+列） | 程序包名 | 1 |
| `wcs_car` | 四向车设备配置（含电量/故障/充电/任务状态） | 2 |
| `wcs_car_addr` | 四向车地址（IP/端口/扩展JSON） | 2 |
| `wcs_elevator` | 提升机配置（含受控小车/目标层） | 2 |
| `wcs_elevator_addr` | 提升机地址 | 2 |
| `wcs_conveyor` | 输送线参数+状态 | 2 |
| `wcs_charger` | 充电桩 | 2 |
| `wcs_device_task` | 设备作业任务（对应文档"设备任务表"） | 3 |
| `wcs_task_change_log` | 任务手工更改留痕（操作员/时间/前后状态） | 3 |
| `wcs_plc_segment` | PLC 段状态（读/监听/写入） | 4 |
| `wcs_plc_log` | PLC 段日志（重发/删除） | 5 |
| `wcs_http_log` | HTTP 日志（改参数重试） | 5 |

SQL 脚本：`wms-module/sql/wcs_monitor_tables.sql`、`wcs_monitor_menu.sql`（均已执行入库）；传输线地图增量脚本 `wms-module/sql/wcs_conveyor_pallet.sql`（新建托盘实时位置表 + 菜单 2104 / 按钮 2142）。

### 传输线地图数据约定
现场 PLC / WCS 调用 `POST /wms/wcs/action/conveyor/palletReport` 上报托盘位置：
```json
{ "lineCode":"GO", "palletCode":"P001", "segmentNo":3, "totalSegments":12,
  "progress":20, "direction":"GO", "taskNo":"T001", "palletStatus":1, "source":"PLC" }
```
- `lineCode`：`GO`=去程线，`BACK`=回程线；每条线固定 12 段。
- `segmentNo`：当前段号（1~12）；`progress`：段内进度（0~100）。
- 页面每秒轮询当前托盘，段号变化时对应传输带闪亮；无现场数据时可点「模拟传送」本地演示。

---

## 三、后端架构：两个通用控制器

避免为 11 张表各写一套 CRUD，采用：

### 1. `WcsDataController` —— 通用数据网关
- `GET /wms/wcs/data/{表}` 分页查询（支持字段精确过滤 + 关键字模糊 + 字典所需全字段）
- `POST /wms/wcs/data/{表}` 新增
- `PUT /wms/wcs/data/{表}/{id}` 修改
- `DELETE /wms/wcs/data/{表}/{id}` 逻辑删除（日志表走物理删除）
- 安全：表名白名单、字段取自 information_schema、值全部 `?` 绑定、审计字段服务端维护。
- 兼容特殊表：`sys_oper_log` 主键为 `oper_id` 且无 `deleted` 字段，已适配。

### 2. `WcsActionController` —— 特殊动作
| 动作 | 接口 | 说明 |
|---|---|---|
| 设备侧 | `/wcs/action/car.cancelTask` `car.markDone` `car.charge` `car.stopCharge` | 小车取消任务/完成/充电/关充 |
| 提升机 | `/wcs/action/elevator.unbindCar` `elevator.markDone` `/wcs/action/elevator/gotoFloor` | 解绑/完成/楼层跳转（**密码二次确认**） |
| 任务侧 | `/wcs/action/task.pause` `task.resume` `task.cancel` `task/changeStatus` | 暂停/恢复/取消/手工改状态，**全部留痕** |
| PLC 侧 | `/wcs/action/plc/read` `plc/write` `plc.monitorOn` `plc.monitorOff` | 读取/写入/监听开关 |
| 日志侧 | `/wcs/action/log/retry` | 重发/重试 |

所有动作统一写 `wcs_task_change_log`，满足"记录操作员和时间"要求。

---

## 四、关键交互（对照文档要求）

- ✅ **启停二次确认**：模块一线程启停、设备操作、任务改状态、日志重试/删除，全部弹确认框。
- ✅ **操作账号与时间**：网关和服务端动作自动写 `create_by/update_by/create_time`。
- ✅ **Excel 地址导入**：文档要求"读四向车.excel/提升机.excel 配置"——目前提供地址配置页手动增改（含 `extra_json` 存扩展字段）。**Excel 文件上传解析待拿到实际 Excel 文件后补**（需确认列结构）。
- ✅ **字典翻译**：任务状态、设备状态、故障状态等用字典在表格内彩色标签展示。
- ✅ **自动刷新**：各页面可开 3 秒自动刷新，实时看设备/任务状态。

---

## 五、五个待确认卡点（不改变现状，需业务拍板）

1. **提升机有没有任务队列？**（文档原文"谭洋这边讨论"）——影响任务完成逻辑；当前按"单任务"实现。
2. **任务暂停/恢复/取消调 WMS 接口**——当前先改本地 `wcs_device_task` 状态并留痕；**真实 WMS 接口地址/参数待对齐**后接入。
3. **输送线"区域编码"含义**——当前按 `warehouse_zone.zone_code` 处理，待业务确认。
4. **PLC 状态走 Redis**——当前 PLC 读写落库；代码里已标 `// Redis 接入点` 注释，接现场 Redis 时补 `RedisTemplate` 即可。
5. **Excel 地址文件列结构**——拿到 `四向车.excel`/`提升机.excel` 后补导入解析。

---

## 六、构建与部署

```bash
# 后端
cd RuoYi-Cloud-master/RuoYi-Cloud-master
mvn -o -q -pl ruoyi-modules/ruoyi-wms -am compile     # 已验证零报错

# 前端
cd RuoYi-Cloud-Vue3
npm run build:prod                                     # 已验证构建成功

# 一键启停
start-all.bat / stop-all.bat                           # 根目录

# 数据库脚本（已执行）
wms-module/sql/wcs_monitor_tables.sql
wms-module/sql/wcs_monitor_menu.sql
```

访问：前端 http://localhost:8081 → 总控菜单。
