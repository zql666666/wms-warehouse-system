package com.example.wms_module.entity;

import com.baomidou.mybatisplus.annotation.FieldStrategy;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableLogic;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * 后台线程操作记录（每个线程的动作流水）
 * 表结构遵循《WMS数据库设计说明书》的通用字段约定。
 */
@Data
@TableName("wms_thread_log")
public class ThreadLog {
    private Long id;
    private String jobKey;
    private String jobName;
    private String action;       // START / STOP / CREATE / UPDATE / DELETE / ERROR
    private String info;
    private LocalDateTime createTime;
    private LocalDateTime updateTime;
    private String createBy;
    private String updateBy;
    // 逻辑删除：0-未删除 1-已删除
    @TableLogic
    @TableField(updateStrategy = FieldStrategy.ALWAYS)
    private Integer deleted;
    private String sysOrgCode;
}
