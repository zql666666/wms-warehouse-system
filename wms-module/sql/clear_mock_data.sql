-- =============================================================
-- WCS 监控后台 —— 清理模拟数据
-- 目标库: ry-cloud
-- =============================================================
USE `ry-cloud`;

-- 1. 清理传输线模拟托盘 (避免地图上出现残留的 SIM 托盘)
DELETE FROM `wcs_conveyor_pallet` WHERE `source` = 'SIM';

-- 2. 清理其他模块模拟数据 (可选)
DELETE FROM `wcs_car` WHERE `car_no` LIKE 'SIM%';
DELETE FROM `wcs_elevator` WHERE `elevator_no` LIKE 'SIM%';
DELETE FROM `wcs_device_task` WHERE `device_task_id` LIKE 'SIM%';
