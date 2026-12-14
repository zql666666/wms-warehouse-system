package com.example.wms_module.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.example.wms_module.entity.MainTask;
import com.example.wms_module.mapper.MainTaskMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/task/report")
public class TaskReportController {

    @Autowired
    private MainTaskMapper mainTaskMapper;

    // 查询接口 (查数据库)
    @GetMapping("/list")
    public Map<String, Object> list(@RequestParam(required = false) String taskNo,
                                    @RequestParam(required = false) Integer taskType) {
        QueryWrapper<MainTask> wrapper = new QueryWrapper<>();
        if (taskNo != null && !taskNo.isEmpty()) {
            wrapper.like("task_no", taskNo);
        }
        if (taskType != null) {
            wrapper.eq("task_type", taskType);
        }
        List<MainTask> list = mainTaskMapper.selectList(wrapper);

        Map<String, Object> result = new HashMap<>();
        result.put("code", 200);
        result.put("msg", "success");
        result.put("rows", list);
        return result;
    }

    // 发送指令并更新数据库
    @PostMapping("/command/{id}")
    public Map<String, Object> sendCommand(@PathVariable Long id, @RequestParam String command) {
        System.out.println(">>> 对任务 " + id + " 发送指令: " + command);
        MainTask task = mainTaskMapper.selectById(id);
        Map<String, Object> result = new HashMap<>();
        
        if (task == null) {
            result.put("code", 404);
            result.put("msg", "任务不存在");
            return result;
        }

        // 根据指令修改数据库中的 status 状态
        String newStatus = task.getStatus();
        if ("启动输送线".equals(command)) {
            newStatus = "2-输送线开始";
        } else if ("启动四向车".equals(command)) {
            newStatus = "4-四向车开始";
        } else if ("完成入库".equals(command) || "完成出库".equals(command) || "完成移库".equals(command)) {
            newStatus = "5-完成";
        } else if ("取消任务".equals(command) || "强制取消".equals(command)) {
            newStatus = "6-取消";
        } else if ("上报失败".equals(command)) {
            newStatus = "7-上报失败";
        }

        task.setStatus(newStatus);
        mainTaskMapper.updateById(task);

        result.put("code", 200);
        result.put("msg", "指令 [" + command + "] 已下发，状态已更新为 [" + newStatus + "]");
        return result;
    }
}