# WCS 监控后台 —— 全表字段格式清单

> 字段格式参照 `四向车.xlsx` / `提升机.xlsx`：**名称 | 数据类型 | 读写 | 地址 | 备注**。
> 数据库表地址写作 `ry-cloud.<表名>.<字段名>`；“读写=系统”表示审计/主键字段由服务端维护。
> 保留字字段（如 `last_value`、`row`、`col`）在 SQL 中必须反引号包裹。

---

## 一、PLC 点位字典原文（四向车.xlsx / 提升机.xlsx）

> 字段格式：**名称 / 数据类型 / 读写 / 地址 / 备注**（DB 地址即 PLC 数据块中的“地址”）。

### 1.1 四向车.xlsx · 写入字段（DB107）

| 名称 | 数据类型 | 读写 | 地址 | 备注 |
|---|---|---|---|---|
| 车号 | Int | 写 | DB107.DBW0 | |
| 任务标志 | Int | 写 | DB107.DBW2 | 0=待机，1=新任务 |
| 任务类型 | Int | 写 | DB107.DBW4 | 0=无 1=移动 5=充电任务 6=结束充电 |
| 起点排 | Int | 写 | DB107.DBW6 | 1到最大//子道 |
| 起点列 | Int | 写 | DB107.DBW8 | 1到最大//子道 |
| 目的排 | Int | 写 | DB107.DBW10 | 1到最大//子道 |
| 目的列 | Int | 写 | DB107.DBW12 | 1到最大//母道 |
| 任务层 | Int | 写 | DB107.DBW14 | 1到最大 |
| 起点举货状态 | Int | 写 | DB107.DBW16 | 0=无 1=举货 2=放货 3=不动作 |
| 终点举货状态 | Int | 写 | DB107.DBW18 | 0=无 1=举货 2=放货 3=不动作 |
| 任务号 | DInt | 写 | DB107.DBD20 | 从1开始累加 |
| 任务完成 | Int | 写 | DB107.DBW24 | 10=任务完成 20=删除任务（任务完成后额外写一次） |
| 拐点[1].排 | Int | 写 | DB107.DBW30 | |
| 拐点[1].列 | Int | 写 | DB107.DBW32 | |
| 拐点[2].排 | Int | 写 | DB107.DBW34 | |
| 拐点[2].列 | Int | 写 | DB107.DBW36 | |
| 拐点[3].排 | Int | 写 | DB107.DBW38 | |
| 拐点[3].列 | Int | 写 | DB107.DBW40 | |
| 拐点[4].排 | Int | 写 | DB107.DBW42 | |
| 拐点[4].列 | Int | 写 | DB107.DBW44 | |

### 1.2 四向车.xlsx · 读取字段（DB108）

| 名称 | 数据类型 | 读写 | 地址 | 备注 |
|---|---|---|---|---|
| 车号 | Int | 读 | DB108.DBW0 | |
| 任务状态 | Int | 读 | DB108.DBW2 | 1-待机；2-任务执行中；3-任务完成 |
| 四向车模式 | Int | 读 | DB108.DBW4 | 0=关闭 1=联机 2=单机自动 3=维修 |
| 当前任务号 | DInt | 读 | DB108.DBD6 | |
| 当前任务类型 | Int | 读 | DB108.DBW10 | 0=无 1=移动 5=充电任务 6=结束充电 |
| 当前排 | Int | 读 | DB108.DBW12 | |
| 当前列 | Int | 读 | DB108.DBW14 | |
| 当前层 | Int | 读 | DB108.DBW16 | |
| 电池电压 | Int | 读 | DB108.DBW18 | 单位V |
| 电池剩余容量 | Int | 读 | DB108.DBW20 | 容量百分比 |
| 四向车位置状态 | Int | 读 | DB108.DBW22 | 0=初始化,1=在子道，2=在母道，3=在提升机，4=在充电位 |
| 四向车升降位置 | Int | 读 | DB108.DBW24 | 0=初始化,1=在子道，2=在母道，3=在举货位 |
| 心跳 | Int | 读 | DB108.DBW26 | 1-32767 |
| 故障代码 | Dint | 读 | DB108.DBD28 | 0无故障 1行走驱动 2升降驱动 4任务超时 5前方异物 6低电量 7起点无货 |
| 电流 | Int | 读 | DB108.DBW32 | |
| 小车故障 | Bool | 读 | DB108.DBX34.0 | 0=无故障 1=有故障 |
| 货物状态 | Bool | 读 | DB108.DBX34.1 | 0=车上无货 2=车上有货 |
| 电量低 | Bool | 读 | DB108.DBX34.2 | 0=正常 1=电量低（30%以下） |
| 充电状态 | Bool | 读 | DB108.DBX34.3 | 0=未充电，1=充电中 |

### 1.3 提升机.xlsx · 写入字段（DB15）

| 名称 | 数据类型 | 读写 | 地址 | 备注 |
|---|---|---|---|---|
| 设备号 | Int | 写 | DB15.DBW0 | |
| 任务标志 | Int | 写 | DB15.DBW2 | 0=待机，1=新任务 |
| 任务类型 | Int | 写 | DB15.DBW4 | 0=无 1=入库 2=出库 3=货换层 4=车换层 |
| 起点层 | Int | 写 | DB15.DBW6 | 1到最大 |
| 终点层 | Int | 写 | DB15.DBW8 | 1到最大 |
| 任务号 | DInt | 写 | DB15.DBD10 | 从1开始累加 |
| 任务完成 | Int | 写 | DB15.DBW14 | 10=任务完成 20=删除任务（没用到） |

### 1.4 提升机.xlsx · 读取字段（DB16）

| 名称 | 数据类型 | 读写 | 地址 | 备注 |
|---|---|---|---|---|
| 设备号 | Int | 读 | DB16.DBW0 | |
| 任务状态 | Int | 读 | DB16.DBW2 | 1-待机；2-任务执行中；3-任务完成 |
| 工作模式 | Int | 读 | DB16.DBW4 | 0=关闭 1=自动 2=手动 |
| 输出任务号 | DInt | 读 | DB16.DBD6 | |
| 输出任务类型 | Int | 读 | DB16.DBW10 | 0=无 1=入库 2=出库 3=货换层 4=车换层 |
| 当前层 | Int | 读 | DB16.DBW12 | 运动中=0，停稳后为层值 |
| 心跳 | Int | 读 | DB16.DBW14 | 1-32767 |
| 故障状态 | Bool | 读 | DB16.DBX16.0 | |
| 请求取货 | Bool | 读 | DB16.DBX16.1 | |
| 允许放货 | Bool | 读 | DB16.DBX16.2 | |
| 请求入库 | Bool | 读 | DB16.DBX16.3 | |
| 取货完成确认 | Bool | 读 | DB16.DBX16.4 | |
| 放货完成确认 | Bool | 读 | DB16.DBX16.5 | |
| 故障代码 | Dint | 读 | DB16.DBD18.0 | |
| 起点层 | int | 读 | DB16.DBX22.0 | 原表写法 |
| 终点层 | int | 读 | DB16.DBD24.0 | 原表写法 |

---

## 二、已创建表字段清单（按点位字典格式）

#### wms_thread_job（后台线程配置表）

| 名称 | 数据类型 | 读写 | 地址 | 备注 |
|---|---|---|---|---|
| id | bigint | 系统 | ry-cloud.wms_thread_job.id | PK |
| job_key | varchar(64) | 写 | ry-cloud.wms_thread_job.job_key | 线程标识（唯一，英文小写下划线）；NOT NULL |
| job_name | varchar(128) | 写 | ry-cloud.wms_thread_job.job_name | 线程名称；NOT NULL |
| program_package | varchar(128) | 写 | ry-cloud.wms_thread_job.program_package | 程序包名（WCS线程所在程序集） |
| job_group | varchar(64) | 写 | ry-cloud.wms_thread_job.job_group | 线程分组；DEFAULT 'DEFAULT' |
| job_type | varchar(16) | 写 | ry-cloud.wms_thread_job.job_type | 线程类型（While-循环执行 Timer-定时执行）；NOT NULL；DEFAULT 'While' |
| interval_seconds | int | 写 | ry-cloud.wms_thread_job.interval_seconds | 定时执行间隔（秒），仅 Timer 类型有效 |
| exec_cmd | varchar(512) | 写 | ry-cloud.wms_thread_job.exec_cmd | 自定义执行命令，支持 {jobKey}/{jobName} 占位符；为空则用内置心跳脚本 |
| remark | varchar(255) | 写 | ry-cloud.wms_thread_job.remark | 备注 |
| enabled | tinyint | 写 | ry-cloud.wms_thread_job.enabled | 开关（1-开 0-关）；DEFAULT 1 |
| status | varchar(16) | 读 | ry-cloud.wms_thread_job.status | 运行状态（RUNNING-运行中 STOPPED-已停止）；NOT NULL；DEFAULT 'STOPPED' |
| pid | bigint | 读 | ry-cloud.wms_thread_job.pid | 当前进程PID（停止时置空） |
| run_count | int | 读 | ry-cloud.wms_thread_job.run_count | 本次运行已执行次数；NOT NULL；DEFAULT 0 |
| start_count | int | 读 | ry-cloud.wms_thread_job.start_count | 累计启动次数；NOT NULL；DEFAULT 0 |
| error_count | int | 读 | ry-cloud.wms_thread_job.error_count | 累计异常次数；NOT NULL；DEFAULT 0 |
| last_info | varchar(512) | 读 | ry-cloud.wms_thread_job.last_info | 最近执行信息 |
| start_time | datetime | 读 | ry-cloud.wms_thread_job.start_time | 本次启动时间 |
| last_run_time | datetime | 读 | ry-cloud.wms_thread_job.last_run_time | 最近一次执行时间 |
| stop_time | datetime | 读 | ry-cloud.wms_thread_job.stop_time | 最近停止时间 |
| create_time | datetime | 系统 | ry-cloud.wms_thread_job.create_time | 创建时间 |
| update_time | datetime | 系统 | ry-cloud.wms_thread_job.update_time | 更新时间；ON UPDATE |
| create_by | varchar(64) | 系统 | ry-cloud.wms_thread_job.create_by | 创建人 |
| update_by | varchar(64) | 系统 | ry-cloud.wms_thread_job.update_by | 更新人 |
| deleted | tinyint | 系统 | ry-cloud.wms_thread_job.deleted | 逻辑删除标识；DEFAULT 0 |
| sys_org_code | varchar(64) | 系统 | ry-cloud.wms_thread_job.sys_org_code | 创建人登录部门 |

#### wms_thread_log（后台线程操作记录表）

| 名称 | 数据类型 | 读写 | 地址 | 备注 |
|---|---|---|---|---|
| id | bigint | 系统 | ry-cloud.wms_thread_log.id | PK |
| job_key | varchar(64) | 写 | ry-cloud.wms_thread_log.job_key | 线程标识；NOT NULL |
| job_name | varchar(128) | 写 | ry-cloud.wms_thread_log.job_name | 线程名称 |
| action | varchar(16) | 写 | ry-cloud.wms_thread_log.action | 动作（START-启动 STOP-停止 CREATE-新建 UPDATE-修改 DELETE-删除 ERROR-异常）；NOT NULL |
| info | varchar(512) | 写 | ry-cloud.wms_thread_log.info | 操作说明 |
| create_time | datetime | 系统 | ry-cloud.wms_thread_log.create_time | 操作时间 |
| update_time | datetime | 系统 | ry-cloud.wms_thread_log.update_time | 更新时间；ON UPDATE |
| create_by | varchar(64) | 系统 | ry-cloud.wms_thread_log.create_by | 创建人 |
| update_by | varchar(64) | 系统 | ry-cloud.wms_thread_log.update_by | 更新人 |
| deleted | tinyint | 系统 | ry-cloud.wms_thread_log.deleted | 逻辑删除标识；DEFAULT 0 |
| sys_org_code | varchar(64) | 系统 | ry-cloud.wms_thread_log.sys_org_code | 创建人登录部门 |

#### wcs_car（四向车设备配置表）

| 名称 | 数据类型 | 读写 | 地址 | 备注 |
|---|---|---|---|---|
| id | bigint | 系统 | ry-cloud.wcs_car.id | NOT NULL |
| car_no | varchar(32) | 写 | ry-cloud.wcs_car.car_no | 车辆编号(可顺序生成 1,2...)；NOT NULL |
| car_name | varchar(64) | 写 | ry-cloud.wcs_car.car_name | 车辆名称(小车1) |
| library_no | varchar(64) | 写 | ry-cloud.wcs_car.library_no | 立库号 |
| cur_level | int | 读 | ry-cloud.wcs_car.cur_level | 当前立库层 |
| cur_row | int | 读 | ry-cloud.wcs_car.cur_row | 当前行位置 |
| cur_col | int | 读 | ry-cloud.wcs_car.cur_col | 当前列位置 |
| car_mode | tinyint | 读 | ry-cloud.wcs_car.car_mode | 小车模式 0=关闭 1=联机 2=单机自动 3=维修 |
| pos_status | tinyint | 读 | ry-cloud.wcs_car.pos_status | 位置状态 0=初始化 1=在子道 2=在母道 3=在提升机 4=在充电位 |
| lift_status | tinyint | 读 | ry-cloud.wcs_car.lift_status | 升降位置 0=初始化 1=在子道 2=在母道 3=在举货位 |
| battery | int | 读 | ry-cloud.wcs_car.battery | 剩余电量(%) |
| fault_status | tinyint | 读 | ry-cloud.wcs_car.fault_status | 故障状态 0=无故障 1=有故障 |
| fault_code | varchar(64) | 读 | ry-cloud.wcs_car.fault_code | 故障代码(1行走驱动 2升降驱动 4任务超时 5前方异物 6低电量 7起点无货) |
| charge_status | tinyint | 读 | ry-cloud.wcs_car.charge_status | 充电状态 0=未充电 1=充电中 |
| task_status | tinyint | 读 | ry-cloud.wcs_car.task_status | 任务状态 1=待机 2=任务执行中 3=任务完成 |
| heartbeat | bigint | 读 | ry-cloud.wcs_car.heartbeat | 心跳起始值 |
| task_type | tinyint | 读 | ry-cloud.wcs_car.task_type | 任务类型 0=无 1=移动 5=充电任务 6=结束充电 |
| last_task_no | varchar(64) | 读 | ry-cloud.wcs_car.last_task_no | 已完成上次任务号 |
| cur_task_no | varchar(64) | 读 | ry-cloud.wcs_car.cur_task_no | 在处理任务号(关联设备任务表) |
| create_time | datetime | 系统 | ry-cloud.wcs_car.create_time |  |
| update_time | datetime | 系统 | ry-cloud.wcs_car.update_time | ON UPDATE |
| create_by | varchar(64) | 系统 | ry-cloud.wcs_car.create_by |  |
| update_by | varchar(64) | 系统 | ry-cloud.wcs_car.update_by |  |
| sys_org_code | varchar(64) | 系统 | ry-cloud.wcs_car.sys_org_code |  |
| deleted | tinyint | 系统 | ry-cloud.wcs_car.deleted | DEFAULT 0 |

#### wcs_car_addr（四向车地址配置表）

| 名称 | 数据类型 | 读写 | 地址 | 备注 |
|---|---|---|---|---|
| id | bigint | 系统 | ry-cloud.wcs_car_addr.id | NOT NULL |
| car_no | varchar(32) | 写 | ry-cloud.wcs_car_addr.car_no | 车号；NOT NULL |
| car_name | varchar(64) | 写 | ry-cloud.wcs_car_addr.car_name | 车名称 |
| ip_addr | varchar(64) | 写 | ry-cloud.wcs_car_addr.ip_addr | IP地址 |
| port | varchar(32) | 写 | ry-cloud.wcs_car_addr.port | 端口号 |
| extra_json | text | 写 | ry-cloud.wcs_car_addr.extra_json | 扩展字段(来自四向车.excel 的其它配置项, JSON) |
| create_time | datetime | 系统 | ry-cloud.wcs_car_addr.create_time |  |
| update_time | datetime | 系统 | ry-cloud.wcs_car_addr.update_time | ON UPDATE |
| create_by | varchar(64) | 系统 | ry-cloud.wcs_car_addr.create_by |  |
| update_by | varchar(64) | 系统 | ry-cloud.wcs_car_addr.update_by |  |
| sys_org_code | varchar(64) | 系统 | ry-cloud.wcs_car_addr.sys_org_code |  |
| deleted | tinyint | 系统 | ry-cloud.wcs_car_addr.deleted | DEFAULT 0 |

#### wcs_elevator（提升机设备配置表）

| 名称 | 数据类型 | 读写 | 地址 | 备注 |
|---|---|---|---|---|
| id | bigint | 系统 | ry-cloud.wcs_elevator.id | NOT NULL |
| elevator_no | varchar(32) | 写 | ry-cloud.wcs_elevator.elevator_no | 提升机设备号(可顺序生成)；NOT NULL |
| elevator_name | varchar(64) | 写 | ry-cloud.wcs_elevator.elevator_name | 设备名 |
| cur_level | int | 读 | ry-cloud.wcs_elevator.cur_level | 当前层 |
| device_status | tinyint | 读 | ry-cloud.wcs_elevator.device_status | 设备状态 0=离线 1=待机 2=任务执行中 3=任务完成 |
| start_level | int | 读 | ry-cloud.wcs_elevator.start_level | 起点层 |
| end_level | int | 读 | ry-cloud.wcs_elevator.end_level | 终点层 |
| target_level | int | 写 | ry-cloud.wcs_elevator.target_level | 目标层(楼层选择控制用) |
| task_no | varchar(64) | 读 | ry-cloud.wcs_elevator.task_no | 任务号 |
| task_type | tinyint | 读 | ry-cloud.wcs_elevator.task_type | 任务类型 1=入库 2=出库 3=货换层 4=车换层 |
| heartbeat | bigint | 读 | ry-cloud.wcs_elevator.heartbeat | 心跳 |
| fault_status | tinyint | 读 | ry-cloud.wcs_elevator.fault_status | 故障状态 0=无故障 1=有故障 |
| fault_code | varchar(64) | 读 | ry-cloud.wcs_elevator.fault_code | 故障代码(1升降驱动 2任务超时) |
| ctrl_car_no | varchar(32) | 写 | ry-cloud.wcs_elevator.ctrl_car_no | 受控小车编号 |
| ctrl_car_name | varchar(64) | 写 | ry-cloud.wcs_elevator.ctrl_car_name | 受控小车名称 |
| create_time | datetime | 系统 | ry-cloud.wcs_elevator.create_time |  |
| update_time | datetime | 系统 | ry-cloud.wcs_elevator.update_time | ON UPDATE |
| create_by | varchar(64) | 系统 | ry-cloud.wcs_elevator.create_by |  |
| update_by | varchar(64) | 系统 | ry-cloud.wcs_elevator.update_by |  |
| sys_org_code | varchar(64) | 系统 | ry-cloud.wcs_elevator.sys_org_code |  |
| deleted | tinyint | 系统 | ry-cloud.wcs_elevator.deleted | DEFAULT 0 |

#### wcs_elevator_addr（提升机地址配置表）

| 名称 | 数据类型 | 读写 | 地址 | 备注 |
|---|---|---|---|---|
| id | bigint | 系统 | ry-cloud.wcs_elevator_addr.id | NOT NULL |
| elevator_no | varchar(32) | 写 | ry-cloud.wcs_elevator_addr.elevator_no | 提升机设备号；NOT NULL |
| elevator_name | varchar(64) | 写 | ry-cloud.wcs_elevator_addr.elevator_name | 提升机名称 |
| ip_addr | varchar(64) | 写 | ry-cloud.wcs_elevator_addr.ip_addr | IP地址 |
| port | varchar(32) | 写 | ry-cloud.wcs_elevator_addr.port | 端口号 |
| extra_json | text | 写 | ry-cloud.wcs_elevator_addr.extra_json | 扩展字段(来自提升机.excel, JSON) |
| create_time | datetime | 系统 | ry-cloud.wcs_elevator_addr.create_time |  |
| update_time | datetime | 系统 | ry-cloud.wcs_elevator_addr.update_time | ON UPDATE |
| create_by | varchar(64) | 系统 | ry-cloud.wcs_elevator_addr.create_by |  |
| update_by | varchar(64) | 系统 | ry-cloud.wcs_elevator_addr.update_by |  |
| sys_org_code | varchar(64) | 系统 | ry-cloud.wcs_elevator_addr.sys_org_code |  |
| deleted | tinyint | 系统 | ry-cloud.wcs_elevator_addr.deleted | DEFAULT 0 |

#### wcs_conveyor（输送线配置与状态表）

| 名称 | 数据类型 | 读写 | 地址 | 备注 |
|---|---|---|---|---|
| id | bigint | 系统 | ry-cloud.wcs_conveyor.id | NOT NULL |
| conveyor_name | varchar(64) | 写 | ry-cloud.wcs_conveyor.conveyor_name | 输送线名称 |
| ip_addr | varchar(64) | 写 | ry-cloud.wcs_conveyor.ip_addr | 输送线地址 |
| port | varchar(32) | 写 | ry-cloud.wcs_conveyor.port | 端口 |
| zone_code | varchar(64) | 写 | ry-cloud.wcs_conveyor.zone_code | 区域编码(复用 warehouse_zone.zone_code) |
| task_no | varchar(64) | 读 | ry-cloud.wcs_conveyor.task_no | 输送线上任务编号 |
| direction | varchar(16) | 读 | ry-cloud.wcs_conveyor.direction | 运动方向 |
| conveyor_status | tinyint | 读 | ry-cloud.wcs_conveyor.conveyor_status | 输送线状态 1=离线 2=在线 3=故障 |
| fault_code | varchar(64) | 读 | ry-cloud.wcs_conveyor.fault_code | 故障代码(1电机故障 2任务超时) |
| create_time | datetime | 系统 | ry-cloud.wcs_conveyor.create_time |  |
| update_time | datetime | 系统 | ry-cloud.wcs_conveyor.update_time | ON UPDATE |
| create_by | varchar(64) | 系统 | ry-cloud.wcs_conveyor.create_by |  |
| update_by | varchar(64) | 系统 | ry-cloud.wcs_conveyor.update_by |  |
| sys_org_code | varchar(64) | 系统 | ry-cloud.wcs_conveyor.sys_org_code |  |
| deleted | tinyint | 系统 | ry-cloud.wcs_conveyor.deleted | DEFAULT 0 |

#### wcs_charger（充电桩配置表）

| 名称 | 数据类型 | 读写 | 地址 | 备注 |
|---|---|---|---|---|
| id | bigint | 系统 | ry-cloud.wcs_charger.id | NOT NULL |
| charger_no | varchar(32) | 写 | ry-cloud.wcs_charger.charger_no | 充电桩编号；NOT NULL |
| charger_name | varchar(64) | 写 | ry-cloud.wcs_charger.charger_name | 充电桩名称 |
| library_no | varchar(64) | 写 | ry-cloud.wcs_charger.library_no | 立库号 |
| library_name | varchar(128) | 写 | ry-cloud.wcs_charger.library_name | 立库名 |
| level | int | 写 | ry-cloud.wcs_charger.level | 所在层 |
| row | int | 写 | ry-cloud.wcs_charger.row | 所在行 |
| col | int | 写 | ry-cloud.wcs_charger.col | 所在列 |
| cur_status | tinyint | 读 | ry-cloud.wcs_charger.cur_status | 当前状态 0=空闲 1=占用 |
| charging_car_no | varchar(32) | 读 | ry-cloud.wcs_charger.charging_car_no | 在充车号 |
| charge_start_time | datetime | 读 | ry-cloud.wcs_charger.charge_start_time | 在充开始时间 |
| install_time | date | 写 | ry-cloud.wcs_charger.install_time | 安装时间 |
| maintenance_date | date | 写 | ry-cloud.wcs_charger.maintenance_date | 维护日期 |
| create_time | datetime | 系统 | ry-cloud.wcs_charger.create_time |  |
| update_time | datetime | 系统 | ry-cloud.wcs_charger.update_time | ON UPDATE |
| create_by | varchar(64) | 系统 | ry-cloud.wcs_charger.create_by |  |
| update_by | varchar(64) | 系统 | ry-cloud.wcs_charger.update_by |  |
| sys_org_code | varchar(64) | 系统 | ry-cloud.wcs_charger.sys_org_code |  |
| deleted | tinyint | 系统 | ry-cloud.wcs_charger.deleted | DEFAULT 0 |

#### wcs_device_task（设备作业任务表）

| 名称 | 数据类型 | 读写 | 地址 | 备注 |
|---|---|---|---|---|
| id | bigint | 系统 | ry-cloud.wcs_device_task.id | NOT NULL |
| device_task_id | varchar(64) | 写 | ry-cloud.wcs_device_task.device_task_id | 设备任务ID；NOT NULL |
| device_name | varchar(64) | 写 | ry-cloud.wcs_device_task.device_name | 设备名字 |
| device_type | varchar(32) | 写 | ry-cloud.wcs_device_task.device_type | 设备类型(car/elevator/conveyor) |
| device_pos | varchar(64) | 写 | ry-cloud.wcs_device_task.device_pos | 设备位置(小车是仓库层号) |
| wms_task_id | varchar(64) | 写 | ry-cloud.wcs_device_task.wms_task_id | 设备正在作业的WMS下发任务ID(关联 main_task.task_no) |
| pallet_code | varchar(64) | 写 | ry-cloud.wcs_device_task.pallet_code | 当前承载托盘编号 |
| from_pos | varchar(64) | 写 | ry-cloud.wcs_device_task.from_pos | 起始区域位置(小车是仓位编号) |
| to_pos | varchar(64) | 写 | ry-cloud.wcs_device_task.to_pos | 结束区域位置 |
| task_type | tinyint | 写 | ry-cloud.wcs_device_task.task_type | 任务类型 1=入库 2=出库 3=移库 4=盘点 5=充电任务 |
| task_status | tinyint | 写 | ry-cloud.wcs_device_task.task_status | 任务状态 0=执行 1=成功 2=异常 |
| start_time | datetime | 写 | ry-cloud.wcs_device_task.start_time | 开始时间 |
| end_time | datetime | 写 | ry-cloud.wcs_device_task.end_time | 结束时间 |
| create_time | datetime | 系统 | ry-cloud.wcs_device_task.create_time |  |
| update_time | datetime | 系统 | ry-cloud.wcs_device_task.update_time | ON UPDATE |
| create_by | varchar(64) | 系统 | ry-cloud.wcs_device_task.create_by |  |
| update_by | varchar(64) | 系统 | ry-cloud.wcs_device_task.update_by |  |
| sys_org_code | varchar(64) | 系统 | ry-cloud.wcs_device_task.sys_org_code |  |
| deleted | tinyint | 系统 | ry-cloud.wcs_device_task.deleted | DEFAULT 0 |

#### wcs_task_change_log（作业任务手工更改记录表）

| 名称 | 数据类型 | 读写 | 地址 | 备注 |
|---|---|---|---|---|
| id | bigint | 系统 | ry-cloud.wcs_task_change_log.id | NOT NULL |
| device_task_id | varchar(64) | 写 | ry-cloud.wcs_task_change_log.device_task_id | 设备任务ID |
| wms_task_id | varchar(64) | 写 | ry-cloud.wcs_task_change_log.wms_task_id | WMS任务ID |
| before_status | varchar(32) | 写 | ry-cloud.wcs_task_change_log.before_status | 当前状态 |
| after_status | varchar(32) | 写 | ry-cloud.wcs_task_change_log.after_status | 修改后状态 |
| operator | varchar(64) | 写 | ry-cloud.wcs_task_change_log.operator | 操作员 |
| oper_time | datetime | 写 | ry-cloud.wcs_task_change_log.oper_time | 操作时间 |
| reason | varchar(255) | 写 | ry-cloud.wcs_task_change_log.reason | 更改原因 |
| create_time | datetime | 系统 | ry-cloud.wcs_task_change_log.create_time |  |
| update_time | datetime | 系统 | ry-cloud.wcs_task_change_log.update_time | ON UPDATE |
| create_by | varchar(64) | 系统 | ry-cloud.wcs_task_change_log.create_by |  |
| update_by | varchar(64) | 系统 | ry-cloud.wcs_task_change_log.update_by |  |
| sys_org_code | varchar(64) | 系统 | ry-cloud.wcs_task_change_log.sys_org_code |  |
| deleted | tinyint | 系统 | ry-cloud.wcs_task_change_log.deleted | DEFAULT 0 |

#### wcs_plc_segment（PLC段状态表）

| 名称 | 数据类型 | 读写 | 地址 | 备注 |
|---|---|---|---|---|
| id | bigint | 系统 | ry-cloud.wcs_plc_segment.id | NOT NULL |
| seg_code | varchar(64) | 写 | ry-cloud.wcs_plc_segment.seg_code | PLC段编码；NOT NULL |
| seg_name | varchar(128) | 写 | ry-cloud.wcs_plc_segment.seg_name | PLC段名称 |
| ip_addr | varchar(64) | 写 | ry-cloud.wcs_plc_segment.ip_addr | IP地址 |
| port | varchar(32) | 写 | ry-cloud.wcs_plc_segment.port | 端口 |
| seg_status | varchar(32) | 读 | ry-cloud.wcs_plc_segment.seg_status | 运行状态(由Redis同步) |
| last_value | varchar(512) | 读 | ry-cloud.wcs_plc_segment.last_value | 最近读取值 |
| heartbeat | bigint | 读 | ry-cloud.wcs_plc_segment.heartbeat | 心跳 |
| monitor_enabled | tinyint | 写 | ry-cloud.wcs_plc_segment.monitor_enabled | 是否监听 0=否 1=是；DEFAULT 0 |
| last_sync_time | datetime | 读 | ry-cloud.wcs_plc_segment.last_sync_time | 最近同步时间 |
| create_time | datetime | 系统 | ry-cloud.wcs_plc_segment.create_time |  |
| update_time | datetime | 系统 | ry-cloud.wcs_plc_segment.update_time | ON UPDATE |
| create_by | varchar(64) | 系统 | ry-cloud.wcs_plc_segment.create_by |  |
| update_by | varchar(64) | 系统 | ry-cloud.wcs_plc_segment.update_by |  |
| sys_org_code | varchar(64) | 系统 | ry-cloud.wcs_plc_segment.sys_org_code |  |
| deleted | tinyint | 系统 | ry-cloud.wcs_plc_segment.deleted | DEFAULT 0 |

#### wcs_plc_log（PLC段日志表）

| 名称 | 数据类型 | 读写 | 地址 | 备注 |
|---|---|---|---|---|
| id | bigint | 系统 | ry-cloud.wcs_plc_log.id | NOT NULL |
| seg_name | varchar(128) | 写 | ry-cloud.wcs_plc_log.seg_name | 名称 |
| oper_type | varchar(32) | 写 | ry-cloud.wcs_plc_log.oper_type | 操作类型 |
| oper_value | varchar(512) | 写 | ry-cloud.wcs_plc_log.oper_value | 操作值 |
| oper_status | tinyint | 写 | ry-cloud.wcs_plc_log.oper_status | 操作状态 0=成功 1=失败 |
| ip_addr | varchar(64) | 写 | ry-cloud.wcs_plc_log.ip_addr | IP地址 |
| data_type | varchar(32) | 写 | ry-cloud.wcs_plc_log.data_type | 数据类型 |
| fail_msg | varchar(512) | 写 | ry-cloud.wcs_plc_log.fail_msg | 失败信息 |
| retry_count | int | 写 | ry-cloud.wcs_plc_log.retry_count | 重发次数；DEFAULT 0 |
| create_time | datetime | 系统 | ry-cloud.wcs_plc_log.create_time |  |
| update_time | datetime | 系统 | ry-cloud.wcs_plc_log.update_time | ON UPDATE |
| create_by | varchar(64) | 系统 | ry-cloud.wcs_plc_log.create_by |  |
| update_by | varchar(64) | 系统 | ry-cloud.wcs_plc_log.update_by |  |
| sys_org_code | varchar(64) | 系统 | ry-cloud.wcs_plc_log.sys_org_code |  |
| deleted | tinyint | 系统 | ry-cloud.wcs_plc_log.deleted | DEFAULT 0 |

#### wcs_http_log（HTTP接口访问日志表）

| 名称 | 数据类型 | 读写 | 地址 | 备注 |
|---|---|---|---|---|
| id | bigint | 系统 | ry-cloud.wcs_http_log.id | NOT NULL |
| request_id | varchar(64) | 写 | ry-cloud.wcs_http_log.request_id | 请求ID |
| url | varchar(512) | 写 | ry-cloud.wcs_http_log.url | URL |
| req_param | text | 写 | ry-cloud.wcs_http_log.req_param | 入参 |
| resp_param | text | 写 | ry-cloud.wcs_http_log.resp_param | 出参 |
| method | varchar(10) | 写 | ry-cloud.wcs_http_log.method | 方式 post/get |
| status | tinyint | 写 | ry-cloud.wcs_http_log.status | 状态 0=成功 1=失败 |
| access_time | datetime | 写 | ry-cloud.wcs_http_log.access_time | 访问时间 |
| retry_count | int | 写 | ry-cloud.wcs_http_log.retry_count | 重试次数；DEFAULT 0 |
| create_time | datetime | 系统 | ry-cloud.wcs_http_log.create_time |  |
| update_time | datetime | 系统 | ry-cloud.wcs_http_log.update_time | ON UPDATE |
| create_by | varchar(64) | 系统 | ry-cloud.wcs_http_log.create_by |  |
| update_by | varchar(64) | 系统 | ry-cloud.wcs_http_log.update_by |  |
| sys_org_code | varchar(64) | 系统 | ry-cloud.wcs_http_log.sys_org_code |  |
| deleted | tinyint | 系统 | ry-cloud.wcs_http_log.deleted | DEFAULT 0 |

#### wcs_conveyor_pallet（传输线托盘实时位置表）

| 名称 | 数据类型 | 读写 | 地址 | 备注 |
|---|---|---|---|---|
| id | bigint | 系统 | ry-cloud.wcs_conveyor_pallet.id | NOT NULL |
| line_code | varchar(32) | 写 | ry-cloud.wcs_conveyor_pallet.line_code | 线路编码 GO=去程 BACK=回程；NOT NULL |
| pallet_code | varchar(64) | 写 | ry-cloud.wcs_conveyor_pallet.pallet_code | 托盘编号；NOT NULL |
| task_no | varchar(64) | 写 | ry-cloud.wcs_conveyor_pallet.task_no | 关联任务号 |
| segment_no | int | 写 | ry-cloud.wcs_conveyor_pallet.segment_no | 当前段号(1-12)；NOT NULL；DEFAULT 1 |
| total_segments | int | 写 | ry-cloud.wcs_conveyor_pallet.total_segments | 该线路总段数；NOT NULL；DEFAULT 12 |
| progress | int | 写 | ry-cloud.wcs_conveyor_pallet.progress | 段内进度 0-100；NOT NULL；DEFAULT 0 |
| direction | varchar(16) | 写 | ry-cloud.wcs_conveyor_pallet.direction | 运行方向 GO=去程 BACK=回程；NOT NULL；DEFAULT 'GO' |
| pallet_status | tinyint | 写 | ry-cloud.wcs_conveyor_pallet.pallet_status | 托盘状态 0=离场 1=传送中 2=到位 3=异常；NOT NULL；DEFAULT 1 |
| source | varchar(32) | 写 | ry-cloud.wcs_conveyor_pallet.source | 数据来源 PLC/WCS/MANUAL/SIM；DEFAULT 'PLC' |
| report_time | datetime | 写 | ry-cloud.wcs_conveyor_pallet.report_time | 最近上报时间 |
| create_time | datetime | 系统 | ry-cloud.wcs_conveyor_pallet.create_time | 创建时间 |
| update_time | datetime | 系统 | ry-cloud.wcs_conveyor_pallet.update_time | 更新时间；ON UPDATE |
| create_by | varchar(64) | 系统 | ry-cloud.wcs_conveyor_pallet.create_by | 创建人 |
| update_by | varchar(64) | 系统 | ry-cloud.wcs_conveyor_pallet.update_by | 更新人 |
| sys_org_code | varchar(64) | 系统 | ry-cloud.wcs_conveyor_pallet.sys_org_code | 创建人登录部门 |
| deleted | tinyint | 系统 | ry-cloud.wcs_conveyor_pallet.deleted | 逻辑删除 0=否 1=是；DEFAULT 0 |

---

## 三、PLC 点位 ↔ 数据库字段映射速查

| 表字段 | 数据类型 | 读写 | 地址（PLC） | 备注 |
|---|---|---|---|---|
| wcs_car.car_no | varchar(32) | 读/写 | DB108.DBW0 / DB107.DBW0 | 车号 |
| wcs_car.task_status | tinyint | 读 | DB108.DBW2 | 1待机 2执行中 3完成 |
| wcs_car.car_mode | tinyint | 读 | DB108.DBW4 | 0关闭 1联机 2单机自动 3维修 |
| wcs_car.cur_task_no | varchar(64) | 读 | DB108.DBD6 | 当前任务号 |
| wcs_car.task_type | tinyint | 读/写 | DB108.DBW10 / DB107.DBW4 | 1移动 5充电 6结束充电 |
| wcs_car.cur_row | int | 读 | DB108.DBW12 | 当前排 |
| wcs_car.cur_col | int | 读 | DB108.DBW14 | 当前列 |
| wcs_car.cur_level | int | 读 | DB108.DBW16 | 当前层 |
| wcs_car.battery | int | 读 | DB108.DBW20 | 剩余容量百分比 |
| wcs_car.pos_status | tinyint | 读 | DB108.DBW22 | 位置状态 |
| wcs_car.lift_status | tinyint | 读 | DB108.DBW24 | 升降位置 |
| wcs_car.heartbeat | bigint | 读 | DB108.DBW26 | 心跳 |
| wcs_car.fault_code | varchar(64) | 读 | DB108.DBD28 | 故障代码 |
| wcs_car.charge_status | tinyint | 读 | DB108.DBX34.3 | 充电中 |
| wcs_elevator.elevator_no | varchar(32) | 读/写 | DB16.DBW0 / DB15.DBW0 | 设备号 |
| wcs_elevator.device_status | tinyint | 读 | DB16.DBW2 | 任务状态 |
| wcs_elevator.task_no | varchar(64) | 读 | DB16.DBD6 | 输出任务号 |
| wcs_elevator.task_type | tinyint | 读/写 | DB16.DBW10 / DB15.DBW4 | 任务类型 |
| wcs_elevator.cur_level | int | 读 | DB16.DBW12 | 运动中=0 |
| wcs_elevator.heartbeat | bigint | 读 | DB16.DBW14 | 心跳 |
| wcs_elevator.start_level | int | 读/写 | DB16.DBX22.0 / DB15.DBW6 | 起点层（原表地址写法保留） |
| wcs_elevator.end_level | int | 读/写 | DB16.DBD24.0 / DB15.DBW8 | 终点层（原表地址写法保留） |
| wcs_conveyor_pallet.line_code | varchar(32) | 写 | 上报数据 | GO=去程 BACK=回程 |
| wcs_conveyor_pallet.segment_no | int | 写 | 上报数据 | 当前段号 1-12 |
| wcs_conveyor_pallet.progress | int | 写 | 上报数据 | 段内进度 0-100 |

## 四、复用表（未新建，仅列关键字段）

| 表名 | 关键字段 | 用途 |
|---|---|---|
| main_task | task_no / pallet_code / task_type / status | WMS 主任务列表，模块三只读复用 |
| sys_oper_log | oper_id / oper_name / oper_url / oper_time | 操作日志，模块五复用 |
| sys_logininfor | info_id / login_name / login_time / status | 登录日志，模块五复用 |
| warehouse_zone | zone_code / zone_name | 输送线区域编码 |
| sys_config | config_key / config_value | 提升机楼层密码 wcs.elevator.floor.password |

共收录新建表 **14** 张：`wms_thread_job`、`wms_thread_log`、`wcs_car`、`wcs_car_addr`、`wcs_elevator`、`wcs_elevator_addr`、`wcs_conveyor`、`wcs_charger`、`wcs_device_task`、`wcs_task_change_log`、`wcs_plc_segment`、`wcs_plc_log`、`wcs_http_log`、`wcs_conveyor_pallet`。