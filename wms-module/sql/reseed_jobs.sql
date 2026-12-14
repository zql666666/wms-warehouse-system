DELETE FROM wms_thread_job;
DELETE FROM wms_thread_log;

INSERT INTO wms_thread_job (job_key, job_name, remark, job_type, enabled, status) VALUES
('init_project',   'InitProjectJob',     '初始化项目数据',   'While', 1, 'STOPPED'),
('log_clear',      'LogClearJob',        '定时清理日志',     'Timer', 1, 'STOPPED'),
('four_way_car',   'FourWayCarReadJob',  '四向车状态读取',   'While', 1, 'STOPPED'),
('roller_send',    'RollerSendJob',      '滚筒输送线控制',   'While', 1, 'STOPPED'),
('elevator',       'ElevatorJob',        '提升机调度',       'While', 1, 'STOPPED'),
('agv_dispatch',   'AgvDispatchJob',     'AGV 任务调度',     'Timer', 1, 'STOPPED'),
('s7_signal',      'S7SignalJob',        'S7 信号采集',      'While', 1, 'STOPPED'),
('heartbeat',      'HeartbeatJob',       '心跳上报',         'Timer', 1, 'STOPPED');
