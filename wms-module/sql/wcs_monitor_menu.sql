-- =============================================================
-- WCS 监控后台 —— 菜单初始化
-- 挂到 "总控菜单"(menu_id=2002) 下，menu_id 2100+
-- 可重复执行（先删旧再插）
-- =============================================================

DELETE FROM `ry-cloud`.sys_role_menu WHERE menu_id BETWEEN 2100 AND 2199;
DELETE FROM `ry-cloud`.sys_menu WHERE menu_id BETWEEN 2100 AND 2199;

-- 模块一：后台任务监测（在原有 2003 多线程测试基础上，新增菜单入口指向增强页）
INSERT INTO `ry-cloud`.sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time, remark) VALUES
(2100, '设备管理', 2002, 2, 'device', 'wcs/device/index', 'C', '0', '0', 'wcs:device:list', 'monitor', 'admin', NOW(), '四向车/提升机/输送线/充电桩配置与地址'),
(2101, '作业任务监控', 2002, 3, 'taskmonitor', 'wcs/task/index', 'C', '0', '0', 'wcs:task:list', 'form', 'admin', NOW(), '设备作业任务、手工更改记录、WMS主任务'),
(2102, 'PLC段监测', 2002, 4, 'plc', 'wcs/plc/index', 'C', '0', '0', 'wcs:plc:list', 'cpu', 'admin', NOW(), 'PLC段状态读取/监听/写入'),
(2103, '日志管理', 2002, 5, 'wcslog', 'wcs/log/index', 'C', '0', '0', 'wcs:log:list', 'log', 'admin', NOW(), 'PLC日志/HTTP日志/系统日志');

-- 按钮权限点（挂在各菜单下）
INSERT INTO `ry-cloud`.sys_menu (menu_id, menu_name, parent_id, order_num, path, menu_type, visible, status, perms, create_by, create_time) VALUES
(2110, '设备新增', 2100, 1, '#', 'F', '0', '0', 'wcs:device:add', 'admin', NOW()),
(2111, '设备修改', 2100, 2, '#', 'F', '0', '0', 'wcs:device:edit', 'admin', NOW()),
(2112, '设备删除', 2100, 3, '#', 'F', '0', '0', 'wcs:device:remove', 'admin', NOW()),
(2120, '任务改状态', 2101, 1, '#', 'F', '0', '0', 'wcs:task:edit', 'admin', NOW()),
(2121, '任务暂停恢复', 2101, 2, '#', 'F', '0', '0', 'wcs:task:operate', 'admin', NOW()),
(2130, 'PLC写入', 2102, 1, '#', 'F', '0', '0', 'wcs:plc:write', 'admin', NOW()),
(2140, '日志重试', 2103, 1, '#', 'F', '0', '0', 'wcs:log:retry', 'admin', NOW()),
(2141, '日志删除', 2103, 2, '#', 'F', '0', '0', 'wcs:log:remove', 'admin', NOW());

-- 把新菜单授权给 admin 角色(role_id=1)
INSERT INTO `ry-cloud`.sys_role_menu (role_id, menu_id)
SELECT 1, menu_id FROM `ry-cloud`.sys_menu WHERE menu_id BETWEEN 2100 AND 2199;
