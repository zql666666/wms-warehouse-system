-- ============================================================
-- 后台线程控制表（WMS 后台任务/常驻进程）
-- 遵循《WMS数据库设计说明书》的命名规范与通用字段约定：
--   * 表名/字段名：小写+下划线，单数形式
--   * 主键：id；时间字段：create_time / update_time 自动维护
--   * 审计字段：create_by / update_by / deleted / sys_org_code
--   * 索引命名：idx_{字段名} / uk_{字段名}
-- 说明：这两张表服务于「常驻后台进程」的启停控制（区别于 sys_job 的 cron 定时任务）
-- ============================================================

-- 后台线程配置表
CREATE TABLE IF NOT EXISTS wms_thread_job (
    id bigint PRIMARY KEY AUTO_INCREMENT,
    job_key varchar(64) NOT NULL COMMENT '线程标识（唯一，英文小写下划线）',
    job_name varchar(128) NOT NULL COMMENT '线程名称',
    job_group varchar(64) DEFAULT 'DEFAULT' COMMENT '线程分组',
    job_type varchar(16) NOT NULL DEFAULT 'While' COMMENT '线程类型（While-循环执行 Timer-定时执行）',
    interval_seconds int DEFAULT NULL COMMENT '定时执行间隔（秒），仅 Timer 类型有效',
    exec_cmd varchar(512) DEFAULT NULL COMMENT '自定义执行命令，支持 {jobKey}/{jobName} 占位符；为空则用内置心跳脚本',
    remark varchar(255) DEFAULT NULL COMMENT '备注',
    enabled tinyint DEFAULT 1 COMMENT '开关（1-开 0-关）',
    status varchar(16) NOT NULL DEFAULT 'STOPPED' COMMENT '运行状态（RUNNING-运行中 STOPPED-已停止）',
    pid bigint DEFAULT NULL COMMENT '当前进程PID（停止时置空）',
    run_count int NOT NULL DEFAULT 0 COMMENT '本次运行已执行次数',
    start_count int NOT NULL DEFAULT 0 COMMENT '累计启动次数',
    error_count int NOT NULL DEFAULT 0 COMMENT '累计异常次数',
    last_info varchar(512) DEFAULT NULL COMMENT '最近执行信息',
    start_time datetime DEFAULT NULL COMMENT '本次启动时间',
    last_run_time datetime DEFAULT NULL COMMENT '最近一次执行时间',
    stop_time datetime DEFAULT NULL COMMENT '最近停止时间',
    create_time datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_time datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
    create_by varchar(64) DEFAULT NULL COMMENT '创建人',
    update_by varchar(64) DEFAULT NULL COMMENT '更新人',
    deleted tinyint DEFAULT 0 COMMENT '逻辑删除标识',
    sys_org_code varchar(64) DEFAULT NULL COMMENT '创建人登录部门',
    UNIQUE KEY uk_job_key (job_key),
    KEY idx_status (status),
    KEY idx_job_group (job_group),
    KEY idx_enabled (enabled),
    KEY idx_create_time (create_time)
) COMMENT='后台线程配置表';

-- 后台线程操作记录表
CREATE TABLE IF NOT EXISTS wms_thread_log (
    id bigint PRIMARY KEY AUTO_INCREMENT,
    job_key varchar(64) NOT NULL COMMENT '线程标识',
    job_name varchar(128) DEFAULT NULL COMMENT '线程名称',
    action varchar(16) NOT NULL COMMENT '动作（START-启动 STOP-停止 CREATE-新建 UPDATE-修改 DELETE-删除 ERROR-异常）',
    info varchar(512) DEFAULT NULL COMMENT '操作说明',
    create_time datetime DEFAULT CURRENT_TIMESTAMP COMMENT '操作时间',
    update_time datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
    create_by varchar(64) DEFAULT NULL COMMENT '创建人',
    update_by varchar(64) DEFAULT NULL COMMENT '更新人',
    deleted tinyint DEFAULT 0 COMMENT '逻辑删除标识',
    sys_org_code varchar(64) DEFAULT NULL COMMENT '创建人登录部门',
    KEY idx_job_key (job_key),
    KEY idx_action (action),
    KEY idx_create_time (create_time)
) COMMENT='后台线程操作记录表';

-- ------------------------------------------------------------
-- 已有库升级脚本（按需手工执行，重复执行会报错）
-- ------------------------------------------------------------
-- ALTER TABLE wms_thread_job
--   ADD COLUMN job_group varchar(64) DEFAULT 'DEFAULT' COMMENT '线程分组' AFTER job_name,
--   ADD COLUMN exec_cmd varchar(512) DEFAULT NULL COMMENT '自定义执行命令' AFTER job_type,
--   ADD COLUMN interval_seconds int DEFAULT NULL COMMENT '定时执行间隔（秒），仅 Timer 类型有效' AFTER job_type,
--   ADD COLUMN pid bigint DEFAULT NULL COMMENT '当前进程PID' AFTER status,
--   ADD COLUMN run_count int NOT NULL DEFAULT 0 COMMENT '本次运行已执行次数' AFTER pid,
--   ADD COLUMN start_count int NOT NULL DEFAULT 0 COMMENT '累计启动次数' AFTER run_count,
--   ADD COLUMN error_count int NOT NULL DEFAULT 0 COMMENT '累计异常次数' AFTER start_count,
--   ADD COLUMN last_run_time datetime DEFAULT NULL COMMENT '最近一次执行时间' AFTER start_time,
--   ADD COLUMN stop_time datetime DEFAULT NULL COMMENT '最近停止时间' AFTER last_run_time,
--   ADD COLUMN create_by varchar(64) DEFAULT NULL COMMENT '创建人',
--   ADD COLUMN update_by varchar(64) DEFAULT NULL COMMENT '更新人',
--   ADD COLUMN deleted tinyint DEFAULT 0 COMMENT '逻辑删除标识',
--   ADD COLUMN sys_org_code varchar(64) DEFAULT NULL COMMENT '创建人登录部门',
--   ADD UNIQUE KEY uk_job_key (job_key),
--   ADD KEY idx_status (status),
--   ADD KEY idx_job_group (job_group),
--   ADD KEY idx_enabled (enabled),
--   ADD KEY idx_create_time (create_time);
--
-- ALTER TABLE wms_thread_log
--   ADD COLUMN create_by varchar(64) DEFAULT NULL COMMENT '创建人',
--   ADD COLUMN update_by varchar(64) DEFAULT NULL COMMENT '更新人',
--   ADD COLUMN deleted tinyint DEFAULT 0 COMMENT '逻辑删除标识',
--   ADD COLUMN sys_org_code varchar(64) DEFAULT NULL COMMENT '创建人登录部门',
--   ADD KEY idx_action (action);
