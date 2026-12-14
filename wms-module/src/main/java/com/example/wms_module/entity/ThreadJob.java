package com.example.wms_module.entity;

import com.baomidou.mybatisplus.annotation.FieldStrategy;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableLogic;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * 后台线程/任务（WCS 风格：每行一个线程）
 * 表结构遵循《WMS数据库设计说明书》的命名规范与通用字段约定。
 */
@Data
@TableName("wms_thread_job")
public class ThreadJob {
    private Long id;
    private String jobKey;       // 任务标识（唯一）
    private String jobName;      // 任务名称
    private String jobGroup;     // 线程分组
    private String remark;       // 备注
    private String jobType;      // 类型: While / Timer
    // 自定义执行命令，支持 {jobKey}/{jobName} 占位符；为空则使用内置心跳脚本
    @TableField(updateStrategy = FieldStrategy.ALWAYS)
    private String execCmd;
    private Integer enabled;     // 开关: 1开 0关
    private String status;       // 运行状态: RUNNING / STOPPED
    private String lastInfo;     // 最近执行信息
    private LocalDateTime startTime; // 本次启动时间
    // pid 需要能被显式置空（进程关闭后清空），ALWAYS 策略让 null 也参与更新
    @TableField(updateStrategy = FieldStrategy.ALWAYS)
    private Long pid;            // 当前真实进程 PID
    private Integer runCount;    // 本次运行已执行次数
    private Integer startCount;  // 累计启动次数
    private LocalDateTime lastRunTime; // 最近一次执行时间
    @TableField(updateStrategy = FieldStrategy.ALWAYS)
    private LocalDateTime stopTime;   // 最近停止时间
    private Integer errorCount;  // 累计异常次数
    private LocalDateTime createTime;
    private LocalDateTime updateTime;
    private String createBy;     // 创建人
    private String updateBy;     // 更新人
    // 逻辑删除：0-未删除 1-已删除
    @TableLogic
    @TableField(updateStrategy = FieldStrategy.ALWAYS)
    private Integer deleted;
    private String sysOrgCode;   // 创建人登录部门
}
