-- =============================================================
-- WCS 监控后台 —— 传输线托盘实时位置（去程 / 回程各一条）
-- 目标库: ry-cloud
-- 说明: 现场 PLC / WCS 通过 /wcs/action/conveyor/palletReport 上报
--       托盘所在线路、段号、段内进度；前端地图按段点亮。
-- =============================================================

USE `ry-cloud`;

CREATE TABLE IF NOT EXISTS `wcs_conveyor_pallet` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `line_code` varchar(32) NOT NULL COMMENT '线路编码 GO=去程 BACK=回程',
  `pallet_code` varchar(64) NOT NULL COMMENT '托盘编号',
  `task_no` varchar(64) DEFAULT NULL COMMENT '关联任务号',
  `segment_no` int NOT NULL DEFAULT 1 COMMENT '当前段号(1-12)',
  `total_segments` int NOT NULL DEFAULT 12 COMMENT '该线路总段数',
  `progress` int NOT NULL DEFAULT 0 COMMENT '段内进度 0-100',
  `direction` varchar(16) NOT NULL DEFAULT 'GO' COMMENT '运行方向 GO=去程 BACK=回程',
  `pallet_status` tinyint NOT NULL DEFAULT 1 COMMENT '托盘状态 0=离场 1=传送中 2=到位 3=异常',
  `source` varchar(32) DEFAULT 'PLC' COMMENT '数据来源 PLC/WCS/MANUAL/SIM',
  `report_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '最近上报时间',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `create_by` varchar(64) DEFAULT NULL COMMENT '创建人',
  `update_by` varchar(64) DEFAULT NULL COMMENT '更新人',
  `sys_org_code` varchar(64) DEFAULT NULL COMMENT '创建人登录部门',
  `deleted` tinyint DEFAULT 0 COMMENT '逻辑删除 0=否 1=是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_line_pallet` (`line_code`, `pallet_code`, `deleted`),
  KEY `idx_status` (`pallet_status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='传输线托盘实时位置表';

-- -------------------------------------------------------------
-- 菜单：总控菜单(2002) 下新增「传输线地图」
-- -------------------------------------------------------------
DELETE FROM `ry-cloud`.sys_role_menu WHERE menu_id IN (2104, 2142);
DELETE FROM `ry-cloud`.sys_menu WHERE menu_id IN (2104, 2142);

INSERT INTO `ry-cloud`.sys_menu
  (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time, remark)
VALUES
  (2104, '传输线地图', 2002, 6, 'conveymap', 'wcs/conveyor/index', 'C', '0', '0', 'wcs:conveyor:list', 'guide', 'admin', NOW(), '去程/回程双线托盘传送动画');

INSERT INTO `ry-cloud`.sys_menu
  (menu_id, menu_name, parent_id, order_num, path, menu_type, visible, status, perms, create_by, create_time)
VALUES
  (2142, '托盘位置上报', 2104, 1, '#', 'F', '0', '0', 'wcs:conveyor:report', 'admin', NOW());

INSERT INTO `ry-cloud`.sys_role_menu (role_id, menu_id)
SELECT 1, menu_id FROM `ry-cloud`.sys_menu WHERE menu_id IN (2104, 2142);
