package com.example.wms_module.controller;

import com.example.wms_module.config.JobManager;
import com.example.wms_module.entity.ThreadJob;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * 后台线程控制接口（WCS 风格报表）
 * 注意：若依网关 /wms/** 会剥离前缀，微服务下前端用 /wms/thread/* 访问；
 * 独立工程(9090) 直接用 /thread/* 访问。两者后端均收 /thread。
 */
@RestController
@RequestMapping("/thread")
public class ThreadJobController {

    @Autowired
    private JobManager jobManager;

    /** 线程列表 + 汇总（状态以真实进程为准） */
    @GetMapping("/jobs")
    public Map<String, Object> jobs() {
        Map<String, Object> res = new HashMap<>();
        res.put("code", 200);
        res.put("msg", "success");
        res.put("rows", jobManager.listJobs());
        res.put("summary", jobManager.summary());
        return res;
    }

    /** 启动单个线程 */
    @PostMapping("/start")
    public Map<String, Object> start(@RequestBody Map<String, String> p) {
        String jobKey = p.get("jobKey");
        jobManager.start(jobKey);
        return ok("线程 [" + jobKey + "] 已启动");
    }

    /** 停止单个线程（返回是否已确认进程关闭） */
    @PostMapping("/stop")
    public Map<String, Object> stop(@RequestBody Map<String, String> p) {
        String jobKey = p.get("jobKey");
        JobManager.StopResult r = jobManager.stop(jobKey);
        Map<String, Object> m = new HashMap<>();
        m.put("code", 200);
        m.put("msg", r.isConfirmed()
                ? ("线程 [" + jobKey + "] 已停止，PID=" + r.getPid() + " 进程树已确认关闭")
                : ("线程 [" + jobKey + "] 已停止，PID=" + r.getPid() + "（进程已退出）"));
        m.put("jobKey", jobKey);
        m.put("pid", r.getPid());
        m.put("confirmed", r.isConfirmed());
        return m;
    }

    /** 启动全部 */
    @PostMapping("/startAll")
    public Map<String, Object> startAll() {
        jobManager.startAll();
        String tip = jobManager.consumeBatchMessage();
        return ok(tip != null ? tip : "已启动全部线程");
    }

    /** 停止全部 */
    @PostMapping("/stopAll")
    public Map<String, Object> stopAll() {
        jobManager.stopAll();
        return ok("已停止全部线程");
    }

    /** 操作流水（记录每个线程的动作） */
    @GetMapping("/logs")
    public Map<String, Object> logs(@RequestParam(defaultValue = "50") Integer limit) {
        Map<String, Object> res = new HashMap<>();
        res.put("code", 200);
        res.put("msg", "success");
        res.put("rows", jobManager.recentLogs(limit));
        return res;
    }

    /** 某个线程的进程输出（记录每个线程的工作情况） */
    @GetMapping("/output")
    public Map<String, Object> output(@RequestParam String jobKey,
                                      @RequestParam(defaultValue = "50") Integer lines) {
        List<String> rows = jobManager.outputTail(jobKey, lines);
        Map<String, Object> res = new HashMap<>();
        res.put("code", 200);
        res.put("msg", "success");
        res.put("rows", rows);
        return res;
    }

    /** 新建线程配置（可指定自定义执行命令，可选择立即启动） */
    @PostMapping("/create")
    public Map<String, Object> create(@RequestBody Map<String, Object> form) {
        ThreadJob job = new ThreadJob();
        job.setJobKey(str(form.get("jobKey")));
        job.setJobName(str(form.get("jobName")));
        job.setRemark(str(form.get("remark")));
        job.setJobType(str(form.get("jobType")));
        job.setExecCmd(str(form.get("execCmd")));
        boolean autoStart = Boolean.parseBoolean(str(form.get("autoStart")));
        jobManager.create(job, autoStart);
        return ok("线程 [" + job.getJobKey() + "] 已创建" + (autoStart ? "并已启动" : ""));
    }

    /** 修改线程配置 */
    @PostMapping("/update")
    public Map<String, Object> update(@RequestBody Map<String, Object> form) {
        ThreadJob job = new ThreadJob();
        job.setJobKey(str(form.get("jobKey")));
        job.setJobName(str(form.get("jobName")));
        job.setRemark(str(form.get("remark")));
        job.setJobType(str(form.get("jobType")));
        job.setExecCmd(str(form.get("execCmd")));
        jobManager.update(job);
        return ok("线程 [" + job.getJobKey() + "] 已更新");
    }

    /** 删除线程配置（若在运行会先强杀进程） */
    @PostMapping("/delete")
    public Map<String, Object> delete(@RequestBody Map<String, String> p) {
        String jobKey = p.get("jobKey");
        jobManager.delete(jobKey);
        return ok("线程 [" + jobKey + "] 已删除");
    }

    /** 恢复被逻辑删除的线程 */
    @PostMapping("/restore")
    public Map<String, Object> restore(@RequestBody Map<String, String> p) {
        String jobKey = p.get("jobKey");
        jobManager.restore(jobKey);
        return ok("线程 [" + jobKey + "] 已恢复");
    }

    /** 已逻辑删除的线程列表 */
    @GetMapping("/deleted")
    public Map<String, Object> deleted() {
        Map<String, Object> res = new HashMap<>();
        res.put("code", 200);
        res.put("msg", "success");
        res.put("rows", jobManager.listDeleted());
        return res;
    }

    private static String str(Object v) {
        return v == null ? null : String.valueOf(v);
    }

    private Map<String, Object> ok(String msg) {
        Map<String, Object> m = new HashMap<>();
        m.put("code", 200);
        m.put("msg", msg);
        return m;
    }
}
