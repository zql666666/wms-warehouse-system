package com.example.wms_module.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

@Data
@TableName("main_task")
public class MainTask {
    private Long id;
    private String taskNo;
    private String palletCode;
    private Integer taskType; // 1-入库 2-出库 3-移库
    private Long orderId;
    private Long orderDetailId;
    private Integer sourceRow;
    private Integer sourceCol;
    private Integer sourceLevel;
    private Integer targetRow;
    private Integer targetCol;
    private Integer targetLevel;
    private String status; // 任务状态
    private Integer priority;
    private String errorMsg;
}