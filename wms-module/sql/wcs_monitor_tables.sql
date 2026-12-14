-- =============================================================
-- WCS 监控后台 —— 五大模块数据表
-- 目标库: ry-cloud
-- 设计原则: 优先复用现有表 (main_task / sys_oper_log / warehouse_zone /
--           sys_dict_data / sys_logininfor)，仅当现有表无法满足时新建。
-- 新建表统一带: create_time / update_time / create_by / update_by /
--              sys_org_code / deleted  (与若依规范一致)
-- =============================================================

-- -------------------------------------------------------------
-- 模块一：后台任务监测 —— 补齐 "程序包名" 字段
-- -------------------------------------------------------------
SET @col_exists = (SELECT COUNT(*) FROM information_schema.columns
  WHERE table_schema='ry-cloud' AND table_name='wms_thread_job' AND column_name='program_package');
SET @ddl = IF(@col_exists = 0,
  'ALTER TABLE `ry-cloud`.`wms_thread_job` ADD COLUMN `program_package` varchar(128) DEFAULT NULL COMMENT ''程序包名（WCS线程所在程序集）'' AFTER `job_name`',
  'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- -------------------------------------------------------------
-- 模块二：设备管理 - 四向车设备表
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `wcs_car` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `car_no` varchar(32) NOT NULL COMMENT '车辆编号(可顺序生成 1,2...)',
  `car_name` varchar(64) DEFAULT NULL COMMENT '车辆名称(小车1)',
  `library_no` varchar(64) DEFAULT NULL COMMENT '立库号',
  `cur_level` int DEFAULT NULL COMMENT '当前立库层',
  `cur_row` int DEFAULT NULL COMMENT '当前行位置',
  `cur_col` int DEFAULT NULL COMMENT '当前列位置',
  `car_mode` tinyint DEFAULT NULL COMMENT '小车模式 0=关闭 1=联机 2=单机自动 3=维修',
  `pos_status` tinyint DEFAULT NULL COMMENT '位置状态 0=初始化 1=在子道 2=在母道 3=在提升机 4=在充电位',
  `lift_status` tinyint DEFAULT NULL COMMENT '升降位置 0=初始化 1=在子道 2=在母道 3=在举货位',
  `battery` int DEFAULT NULL COMMENT '剩余电量(%)',
  `fault_status` tinyint DEFAULT NULL COMMENT '故障状态 0=无故障 1=有故障',
  `fault_code` varchar(64) DEFAULT NULL COMMENT '故障代码(1行走驱动 2升降驱动 4任务超时 5前方异物 6低电量 7起点无货)',
  `charge_status` tinyint DEFAULT NULL COMMENT '充电状态 0=未充电 1=充电中',
  `task_status` tinyint DEFAULT NULL COMMENT '任务状态 1=待机 2=任务执行中 3=任务完成',
  `heartbeat` bigint DEFAULT NULL COMMENT '心跳起始值',
  `task_type` tinyint DEFAULT NULL COMMENT '任务类型 0=无 1=移动 5=充电任务 6=结束充电',
  `last_task_no` varchar(64) DEFAULT NULL COMMENT '已完成上次任务号',
  `cur_task_no` varchar(64) DEFAULT NULL COMMENT '在处理任务号(关联设备任务表)',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  `create_by` varchar(64) DEFAULT NULL,
  `update_by` varchar(64) DEFAULT NULL,
  `sys_org_code` varchar(64) DEFAULT NULL,
  `deleted` tinyint DEFAULT 0,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_car_no` (`car_no`, `deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='四向车设备配置表';

-- 模块二：四向车地址配置表
CREATE TABLE IF NOT EXISTS `wcs_car_addr` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `car_no` varchar(32) NOT NULL COMMENT '车号',
  `car_name` varchar(64) DEFAULT NULL COMMENT '车名称',
  `ip_addr` varchar(64) DEFAULT NULL COMMENT 'IP地址',
  `port` varchar(32) DEFAULT NULL COMMENT '端口号',
  `extra_json` text COMMENT '扩展字段(来自四向车.excel 的其它配置项, JSON)',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  `create_by` varchar(64) DEFAULT NULL,
  `update_by` varchar(64) DEFAULT NULL,
  `sys_org_code` varchar(64) DEFAULT NULL,
  `deleted` tinyint DEFAULT 0,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_car_addr_no` (`car_no`, `deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='四向车地址配置表';

-- 模块二：提升机设备表
CREATE TABLE IF NOT EXISTS `wcs_elevator` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `elevator_no` varchar(32) NOT NULL COMMENT '提升机设备号(可顺序生成)',
  `elevator_name` varchar(64) DEFAULT NULL COMMENT '设备名',
  `cur_level` int DEFAULT NULL COMMENT '当前层',
  `device_status` tinyint DEFAULT NULL COMMENT '设备状态 0=离线 1=待机 2=任务执行中 3=任务完成',
  `start_level` int DEFAULT NULL COMMENT '起点层',
  `end_level` int DEFAULT NULL COMMENT '终点层',
  `target_level` int DEFAULT NULL COMMENT '目标层(楼层选择控制用)',
  `task_no` varchar(64) DEFAULT NULL COMMENT '任务号',
  `task_type` tinyint DEFAULT NULL COMMENT '任务类型 1=入库 2=出库 3=货换层 4=车换层',
  `heartbeat` bigint DEFAULT NULL COMMENT '心跳',
  `fault_status` tinyint DEFAULT NULL COMMENT '故障状态 0=无故障 1=有故障',
  `fault_code` varchar(64) DEFAULT NULL COMMENT '故障代码(1升降驱动 2任务超时)',
  `ctrl_car_no` varchar(32) DEFAULT NULL COMMENT '受控小车编号',
  `ctrl_car_name` varchar(64) DEFAULT NULL COMMENT '受控小车名称',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  `create_by` varchar(64) DEFAULT NULL,
  `update_by` varchar(64) DEFAULT NULL,
  `sys_org_code` varchar(64) DEFAULT NULL,
  `deleted` tinyint DEFAULT 0,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_elevator_no` (`elevator_no`, `deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='提升机设备配置表';

-- 模块二：提升机地址配置表
CREATE TABLE IF NOT EXISTS `wcs_elevator_addr` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `elevator_no` varchar(32) NOT NULL COMMENT '提升机设备号',
  `elevator_name` varchar(64) DEFAULT NULL COMMENT '提升机名称',
  `ip_addr` varchar(64) DEFAULT NULL COMMENT 'IP地址',
  `port` varchar(32) DEFAULT NULL COMMENT '端口号',
  `extra_json` text COMMENT '扩展字段(来自提升机.excel, JSON)',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  `create_by` varchar(64) DEFAULT NULL,
  `update_by` varchar(64) DEFAULT NULL,
  `sys_org_code` varchar(64) DEFAULT NULL,
  `deleted` tinyint DEFAULT 0,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_elevator_addr_no` (`elevator_no`, `deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='提升机地址配置表';

-- 模块二：输送线配置表(参数+状态监测合一张)
CREATE TABLE IF NOT EXISTS `wcs_conveyor` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `conveyor_name` varchar(64) DEFAULT NULL COMMENT '输送线名称',
  `ip_addr` varchar(64) DEFAULT NULL COMMENT '输送线地址',
  `port` varchar(32) DEFAULT NULL COMMENT '端口',
  `zone_code` varchar(64) DEFAULT NULL COMMENT '区域编码(复用 warehouse_zone.zone_code)',
  `task_no` varchar(64) DEFAULT NULL COMMENT '输送线上任务编号',
  `direction` varchar(16) DEFAULT NULL COMMENT '运动方向',
  `conveyor_status` tinyint DEFAULT NULL COMMENT '输送线状态 1=离线 2=在线 3=故障',
  `fault_code` varchar(64) DEFAULT NULL COMMENT '故障代码(1电机故障 2任务超时)',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  `create_by` varchar(64) DEFAULT NULL,
  `update_by` varchar(64) DEFAULT NULL,
  `sys_org_code` varchar(64) DEFAULT NULL,
  `deleted` tinyint DEFAULT 0,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='输送线配置与状态表';

-- 模块二：充电桩配置表
CREATE TABLE IF NOT EXISTS `wcs_charger` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `charger_no` varchar(32) NOT NULL COMMENT '充电桩编号',
  `charger_name` varchar(64) DEFAULT NULL COMMENT '充电桩名称',
  `library_no` varchar(64) DEFAULT NULL COMMENT '立库号',
  `library_name` varchar(128) DEFAULT NULL COMMENT '立库名',
  `level` int DEFAULT NULL COMMENT '所在层',
  `row` int DEFAULT NULL COMMENT '所在行',
  `col` int DEFAULT NULL COMMENT '所在列',
  `cur_status` tinyint DEFAULT NULL COMMENT '当前状态 0=空闲 1=占用',
  `charging_car_no` varchar(32) DEFAULT NULL COMMENT '在充车号',
  `charge_start_time` datetime DEFAULT NULL COMMENT '在充开始时间',
  `install_time` date DEFAULT NULL COMMENT '安装时间',
  `maintenance_date` date DEFAULT NULL COMMENT '维护日期',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  `create_by` varchar(64) DEFAULT NULL,
  `update_by` varchar(64) DEFAULT NULL,
  `sys_org_code` varchar(64) DEFAULT NULL,
  `deleted` tinyint DEFAULT 0,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_charger_no` (`charger_no`, `deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='充电桩配置表';

-- -------------------------------------------------------------
-- 模块三：设备作业任务监控
-- 说明: WMS 下发任务复用 main_task；本表记录"设备侧"作业任务视图
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `wcs_device_task` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `device_task_id` varchar(64) NOT NULL COMMENT '设备任务ID',
  `device_name` varchar(64) DEFAULT NULL COMMENT '设备名字',
  `device_type` varchar(32) DEFAULT NULL COMMENT '设备类型(car/elevator/conveyor)',
  `device_pos` varchar(64) DEFAULT NULL COMMENT '设备位置(小车是仓库层号)',
  `wms_task_id` varchar(64) DEFAULT NULL COMMENT '设备正在作业的WMS下发任务ID(关联 main_task.task_no)',
  `pallet_code` varchar(64) DEFAULT NULL COMMENT '当前承载托盘编号',
  `from_pos` varchar(64) DEFAULT NULL COMMENT '起始区域位置(小车是仓位编号)',
  `to_pos` varchar(64) DEFAULT NULL COMMENT '结束区域位置',
  `task_type` tinyint DEFAULT NULL COMMENT '任务类型 1=入库 2=出库 3=移库 4=盘点 5=充电任务',
  `task_status` tinyint DEFAULT NULL COMMENT '任务状态 0=执行 1=成功 2=异常',
  `start_time` datetime DEFAULT NULL COMMENT '开始时间',
  `end_time` datetime DEFAULT NULL COMMENT '结束时间',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  `create_by` varchar(64) DEFAULT NULL,
  `update_by` varchar(64) DEFAULT NULL,
  `sys_org_code` varchar(64) DEFAULT NULL,
  `deleted` tinyint DEFAULT 0,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_device_task_id` (`device_task_id`, `deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='设备作业任务表';

-- 模块三：作业任务手工更改记录表
CREATE TABLE IF NOT EXISTS `wcs_task_change_log` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `device_task_id` varchar(64) DEFAULT NULL COMMENT '设备任务ID',
  `wms_task_id` varchar(64) DEFAULT NULL COMMENT 'WMS任务ID',
  `before_status` varchar(32) DEFAULT NULL COMMENT '当前状态',
  `after_status` varchar(32) DEFAULT NULL COMMENT '修改后状态',
  `operator` varchar(64) DEFAULT NULL COMMENT '操作员',
  `oper_time` datetime DEFAULT NULL COMMENT '操作时间',
  `reason` varchar(255) DEFAULT NULL COMMENT '更改原因',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  `create_by` varchar(64) DEFAULT NULL,
  `update_by` varchar(64) DEFAULT NULL,
  `sys_org_code` varchar(64) DEFAULT NULL,
  `deleted` tinyint DEFAULT 0,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='作业任务手工更改记录表';

-- -------------------------------------------------------------
-- 模块四：主要 PLC 段监测（地址在设备表中已配，这里存运行状态）
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `wcs_plc_segment` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `seg_code` varchar(64) NOT NULL COMMENT 'PLC段编码',
  `seg_name` varchar(128) DEFAULT NULL COMMENT 'PLC段名称',
  `ip_addr` varchar(64) DEFAULT NULL COMMENT 'IP地址',
  `port` varchar(32) DEFAULT NULL COMMENT '端口',
  `seg_status` varchar(32) DEFAULT NULL COMMENT '运行状态(由Redis同步)',
  `last_value` varchar(512) DEFAULT NULL COMMENT '最近读取值',
  `heartbeat` bigint DEFAULT NULL COMMENT '心跳',
  `monitor_enabled` tinyint DEFAULT 0 COMMENT '是否监听 0=否 1=是',
  `last_sync_time` datetime DEFAULT NULL COMMENT '最近同步时间',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  `create_by` varchar(64) DEFAULT NULL,
  `update_by` varchar(64) DEFAULT NULL,
  `sys_org_code` varchar(64) DEFAULT NULL,
  `deleted` tinyint DEFAULT 0,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_seg_code` (`seg_code`, `deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='PLC段状态表';

-- -------------------------------------------------------------
-- 模块五：日志管理
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `wcs_plc_log` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `seg_name` varchar(128) DEFAULT NULL COMMENT '名称',
  `oper_type` varchar(32) DEFAULT NULL COMMENT '操作类型',
  `oper_value` varchar(512) DEFAULT NULL COMMENT '操作值',
  `oper_status` tinyint DEFAULT NULL COMMENT '操作状态 0=成功 1=失败',
  `ip_addr` varchar(64) DEFAULT NULL COMMENT 'IP地址',
  `data_type` varchar(32) DEFAULT NULL COMMENT '数据类型',
  `fail_msg` varchar(512) DEFAULT NULL COMMENT '失败信息',
  `retry_count` int DEFAULT 0 COMMENT '重发次数',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  `create_by` varchar(64) DEFAULT NULL,
  `update_by` varchar(64) DEFAULT NULL,
  `sys_org_code` varchar(64) DEFAULT NULL,
  `deleted` tinyint DEFAULT 0,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='PLC段日志表';

CREATE TABLE IF NOT EXISTS `wcs_http_log` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `request_id` varchar(64) DEFAULT NULL COMMENT '请求ID',
  `url` varchar(512) DEFAULT NULL COMMENT 'URL',
  `req_param` text COMMENT '入参',
  `resp_param` text COMMENT '出参',
  `method` varchar(10) DEFAULT NULL COMMENT '方式 post/get',
  `status` tinyint DEFAULT NULL COMMENT '状态 0=成功 1=失败',
  `access_time` datetime DEFAULT NULL COMMENT '访问时间',
  `retry_count` int DEFAULT 0 COMMENT '重试次数',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  `create_by` varchar(64) DEFAULT NULL,
  `update_by` varchar(64) DEFAULT NULL,
  `sys_org_code` varchar(64) DEFAULT NULL,
  `deleted` tinyint DEFAULT 0,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='HTTP接口访问日志表';

-- 说明：模块五(3)系统日志 —— 直接复用若依 sys_logininfor(系统访问记录)
--       + sys_oper_log(操作日志记录)，不新建表。
