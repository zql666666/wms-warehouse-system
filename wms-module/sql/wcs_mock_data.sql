-- =============================================================
-- WCS 监控后台 —— 模拟数据初始化
-- 目标库: ry-cloud
-- =============================================================
USE `ry-cloud`;

-- 1. 传输线托盘模拟数据 (模拟几个不同位置的托盘)
DELETE FROM `wcs_conveyor_pallet` WHERE `source` = 'SIM';

INSERT INTO `wcs_conveyor_pallet` 
(`line_code`, `pallet_code`, `task_no`, `segment_no`, `total_segments`, `progress`, `direction`, `pallet_status`, `source`) 
VALUES 
('GO', 'P-SIM-001', 'T-SIM-101', 2, 12, 45, 'GO', 1, 'SIM'),
('GO', 'P-SIM-002', 'T-SIM-102', 5, 12, 10, 'GO', 1, 'SIM'),
('BACK', 'P-SIM-003', 'T-SIM-103', 8, 12, 70, 'BACK', 1, 'SIM'),
('BACK', 'P-SIM-004', 'T-SIM-104', 12, 12, 100, 'BACK', 2, 'SIM');

-- 2. 四向车模拟数据
DELETE FROM `wcs_car` WHERE `car_no` LIKE 'SIM%';
INSERT INTO `wcs_car` (`car_no`, `car_name`, `library_no`, `cur_level`, `cur_row`, `cur_col`, `car_mode`, `pos_status`, `battery`, `task_status`)
VALUES 
('SIM-CAR-01', '模拟小车01', 'LIB-01', 1, 2, 3, 1, 2, 85, 1),
('SIM-CAR-02', '模拟小车02', 'LIB-01', 2, 1, 5, 1, 1, 42, 2);

-- 3. 提升机模拟数据
DELETE FROM `wcs_elevator` WHERE `elevator_no` LIKE 'SIM%';
INSERT INTO `wcs_elevator` (`elevator_no`, `elevator_name`, `cur_level`, `device_status`, `target_level`, `task_no`)
VALUES 
('SIM-LIFT-01', '模拟提升机01', 3, 1, 5, 'T-SIM-201'),
('SIM-LIFT-02', '模拟提升机02', 1, 2, 2, 'T-SIM-202');

-- 4. 设备任务模拟数据
DELETE FROM `wcs_device_task` WHERE `device_task_id` LIKE 'SIM%';
INSERT INTO `wcs_device_task` (`device_task_id`, `device_name`, `device_type`, `wms_task_id`, `pallet_code`, `from_pos`, `to_pos`, `task_status`)
VALUES 
('SIM-DT-001', '模拟小车01', 'car', 'T-SIM-101', 'P-SIM-001', 'A-01-01', 'B-02-03', 0),
('SIM-DT-002', '模拟提升机01', 'elevator', 'T-SIM-201', 'P-SIM-001', 'L1', 'L5', 0);
