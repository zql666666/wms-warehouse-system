package com.example.wms_module.config;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.UpdateWrapper;
import com.example.wms_module.entity.ThreadJob;
import com.example.wms_module.entity.ThreadLog;
import com.example.wms_module.mapper.ThreadJobMapper;
import com.example.wms_module.mapper.ThreadLogMapper;
import org.springframework.beans.factory.DisposableBean;
import org.springframework.beans.factory.InitializingBean;
import org.springframework.stereotype.Component;

import java.io.File;
import java.io.RandomAccessFile;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * 后台线程运行管理器（WCS 风格，真实 CMD 进程版）
 *
 * 设计要点：
 * 1) 每个 job_key 对应一个真实 Windows CMD 进程（wms_job_runner.bat），
 *    界面启动/停止时后端真正拉起 / 强杀该进程树，并同步写库。
 * 2) 报表状态以【真实 OS 进程】为准，而非数据库里的陈旧字段。
 * 3) startAll / stopAll 与单个启停走完全相同的路径，杜绝重复拉起造成孤儿进程。
 * 4) 停止时先摘除监控线程并等待其退出，再落最终状态，避免"状态复活"竞态。
 */
@Component
public class JobManager implements InitializingBean, DisposableBean {

    private final ThreadJobMapper jobMapper;
    private final ThreadLogMapper logMapper;

    /** jobKey -> 真实操作系统进程 */
    private final Map<String, Process> processes = new ConcurrentHashMap<>();
    /** jobKey -> 进程 PID */
    private final Map<String, Long> pids = new ConcurrentHashMap<>();
    /** jobKey -> 监控线程（把进程运行情况写回数据库报表） */
    private final Map<String, Thread> monitors = new ConcurrentHashMap<>();
    /** jobKey -> 本次运行的会话标识，用于识别"进程已被别人停掉" */
    private final Map<String, Long> sessions = new ConcurrentHashMap<>();
    /** 最近一次批量启动的提示信息 */
    private String lastBatchMessage;

    private static final DateTimeFormatter FMT = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
    private static final Pattern HEARTBEAT = Pattern.compile("heartbeat#(\\d+)");
    private static final long MONITOR_INTERVAL_MS = 3000L;
    private static final long KILL_TIMEOUT_MS = 5000L;
    /** 操作人（独立工程无登录上下文，固定为 system） */
    private static final String CURRENT_USER = "system";

    public JobManager(ThreadJobMapper jobMapper, ThreadLogMapper logMapper) {
        this.jobMapper = jobMapper;
        this.logMapper = logMapper;
    }

    /* ==================== 生命周期 ==================== */

    /**
     * 启动时：先把数据库里的历史状态清成 STOPPED（应用重启后旧进程必然已死），
     * 再为所有 enabled=1 的线程拉起真实进程。
     */
    @Override
    public void afterPropertiesSet() {
        try {
            List<ThreadJob> jobs = jobMapper.selectList(null);
            for (ThreadJob job : jobs) {
                if ("RUNNING".equals(job.getStatus())) {
                    // 上一次运行留下的状态，进程已随应用退出而消失
                    resetStaleStatus(job, "应用重启，上次进程已随服务退出");
                }
            }
            for (ThreadJob job : jobMapper.selectList(new QueryWrapper<ThreadJob>().eq("enabled", 1))) {
                try {
                    startInternal(job, true);
                } catch (Exception e) {
                    // 单个线程启动失败不能拖垮整个应用
                    recordLog(job, "ERROR", "启动失败: " + e.getMessage());
                }
            }
        } catch (Exception e) {
            System.err.println("[JobManager] 初始化线程失败: " + e.getMessage());
        }
    }

    @Override
    public void destroy() {
        try {
            stopAll();
        } catch (Exception ignored) {
        }
    }

    /* ==================== 启动 ==================== */

    /** 启动单个线程（拉起真实 CMD 进程） */
    public synchronized void start(String jobKey) {
        ThreadJob job = requireJob(jobKey);
        if (isRunning(jobKey)) {
            // 已在运行：直接返回，不重复拉起（否则旧进程会成为杀不掉的孤儿）
            return;
        }
        startInternal(job, true);
    }

    private void startInternal(ThreadJob job, boolean recordLog) {
        String script = resolveScript();
        File logFile = logFile(job.getJobKey());
        try {
            Files.createDirectories(logFile.getParentFile().toPath());
            ProcessBuilder pb = buildCommand(job, script);
            pb.directory(new File(System.getProperty("user.dir")));
            pb.redirectOutput(logFile);
            pb.redirectErrorStream(true);
            Process p = pb.start();
            long pid = p.pid();

            processes.put(job.getJobKey(), p);
            pids.put(job.getJobKey(), pid);
            long session = System.nanoTime();
            sessions.put(job.getJobKey(), session);

            job.setEnabled(1);
            job.setStatus("RUNNING");
            job.setStartTime(LocalDateTime.now());
            job.setStopTime(null);
            job.setPid(pid);
            job.setRunCount(0);
            job.setLastRunTime(LocalDateTime.now());
            job.setStartCount(nz(job.getStartCount()) + 1);
            job.setLastInfo("已启动，PID=" + pid + "，等待首次心跳");
            jobMapper.updateById(job);

            // 监控线程：把进程运行情况写回数据库报表
            Thread m = new Thread(new JobMonitor(job.getJobKey(), session), "WCS-Mon-" + job.getJobKey());
            m.setDaemon(true);
            monitors.put(job.getJobKey(), m);
            m.start();

            if (recordLog) recordLog(job, "START", "拉起 CMD 进程 PID=" + pid);
        } catch (Exception e) {
            processes.remove(job.getJobKey());
            pids.remove(job.getJobKey());
            sessions.remove(job.getJobKey());
            job.setStatus("STOPPED");
            job.setPid(null);
            job.setLastInfo("启动失败: " + e.getMessage());
            job.setErrorCount(nz(job.getErrorCount()) + 1);
            jobMapper.updateById(job);
            throw new RuntimeException("启动线程失败: " + e.getMessage(), e);
        }
    }

    /* ==================== 停止 ==================== */

    /** 停止单个线程（强杀真实 CMD 进程树，并确认其真的消失） */
    public synchronized StopResult stop(String jobKey) {
        ThreadJob job = requireJob(jobKey);
        return stopInternal(job, true);
    }

    /**
     * 停止线程并返回"是否确认关闭"。
     * 关键顺序：摘除并 join 监控线程 -> 杀进程树 -> 确认死亡 -> 最后落库。
     * 这样监控线程绝不会在停止之后把状态改回 RUNNING。
     */
    private StopResult stopInternal(ThreadJob job, boolean recordLog) {
        String jobKey = job.getJobKey();

        // 1) 先摘除监控线程并等待其退出，杜绝"状态复活"竞态
        Thread m = monitors.remove(jobKey);
        if (m != null) {
            m.interrupt();
            try {
                m.join(2000);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
            }
        }

        // 2) 取出并移除进程句柄
        Process p = processes.remove(jobKey);
        Long pid = pids.remove(jobKey);
        sessions.remove(jobKey);

        // 3) 强杀整棵进程树（cmd -> bat -> ping），并等待其真正死亡
        boolean killed = killProcessTree(p, pid);

        // 4) 落最终状态（放在最后，保证不会被监控线程覆盖）
        job.setEnabled(0);
        job.setStatus("STOPPED");
        job.setPid(null);
        job.setStopTime(LocalDateTime.now());
        job.setLastInfo(killed
                ? ("已停止，PID=" + pid + " 进程树已确认关闭")
                : ("已停止，PID=" + pid + "（进程已退出或未捕获到）"));
        jobMapper.updateById(job);

        if (recordLog) {
            recordLog(job, "STOP", killed
                    ? ("已强杀 CMD 进程树 PID=" + pid + "，确认关闭")
                    : ("停止 PID=" + pid + "，进程当时已不在运行"));
        }
        return new StopResult(jobKey, pid, killed);
    }

    /**
     * 杀掉进程树并确认其真的消失。
     * taskkill /T 会连带杀掉 cmd 派生的子进程（ping.exe 等）。
     */
    private boolean killProcessTree(Process p, Long pid) {
        boolean ok = true;
        if (pid != null) {
            try {
                Process tk = new ProcessBuilder("taskkill", "/F", "/T", "/PID", String.valueOf(pid))
                        .redirectErrorStream(true).start();
                if (!tk.waitFor(KILL_TIMEOUT_MS, java.util.concurrent.TimeUnit.MILLISECONDS)) {
                    tk.destroyForcibly();
                    ok = false;
                } else {
                    ok = tk.exitValue() == 0;
                }
            } catch (Exception e) {
                ok = false;
            }
        }
        if (p != null) {
            p.destroyForcibly();
            try {
                p.waitFor(KILL_TIMEOUT_MS, java.util.concurrent.TimeUnit.MILLISECONDS);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
            }
        }
        // 最终确认：OS 层面这个 PID 是否真的已经消失
        if (pid != null) {
            ok = !isPidAlive(pid) && ok;
        }
        return ok;
    }

    /** 用 OS 句柄判断 PID 是否存活 */
    public static boolean isPidAlive(long pid) {
        try {
            return ProcessHandle.of(pid).map(ProcessHandle::isAlive).orElse(false);
        } catch (Exception e) {
            return false;
        }
    }

    /* ==================== 批量 ==================== */

    public synchronized void startAll() {
        List<ThreadJob> jobs = jobMapper.selectList(new QueryWrapper<ThreadJob>().orderByAsc("id"));
        int started = 0;
        int skipped = 0;
        for (ThreadJob job : jobs) {
            if (isRunning(job.getJobKey())) {
                skipped++;
                continue; // 已运行则跳过，绝不重复拉起（否则旧进程成孤儿永远杀不掉）
            }
            try {
                startInternal(job, true);
                started++;
            } catch (Exception e) {
                recordLog(job, "ERROR", "启动失败: " + e.getMessage());
            }
        }
        if (started == 0 && skipped > 0) {
            // 全部已在运行，属于正常情况，调用方据此给出友好提示
            lastBatchMessage = "所有线程均已在运行中";
        }
    }

    public synchronized void stopAll() {
        List<ThreadJob> jobs = jobMapper.selectList(new QueryWrapper<ThreadJob>().orderByAsc("id"));
        for (ThreadJob job : jobs) {
            if (isRunning(job.getJobKey()) || processes.containsKey(job.getJobKey())) {
                stopInternal(job, true);
            } else if ("RUNNING".equals(job.getStatus())) {
                // 数据库说在跑但其实没进程（例如进程被外部杀掉），也要把报表纠正过来
                resetStaleStatus(job, "进程已不存在，状态自动纠正");
            }
        }
    }

    /* ==================== 查询（报表真值源） ==================== */

    /**
     * 报表列表：先做一次对账，把数据库状态纠正成与真实进程一致，再返回。
     */
    public List<ThreadJob> listJobs() {
        reconcile();
        return jobMapper.selectList(new QueryWrapper<ThreadJob>().orderByAsc("id"));
    }

    /**
     * 对账：数据库状态 vs 真实进程。以真实进程为准修正数据库。
     */
    public synchronized void reconcile() {
        List<ThreadJob> jobs = jobMapper.selectList(null);
        for (ThreadJob job : jobs) {
            String key = job.getJobKey();
            boolean alive = isRunning(key);
            if (alive) {
                if (!"RUNNING".equals(job.getStatus())) {
                    job.setStatus("RUNNING");
                    jobMapper.updateById(job);
                }
            } else if ("RUNNING".equals(job.getStatus())) {
                // 进程确实没了（被外部 kill / 应用重启后遗留），纠正报表
                resetStaleStatus(job, "检测到进程已不存在，报表状态自动纠正为已停止");
            }
        }
    }

    /** 线程是否真的在运行（以进程句柄为准） */
    public boolean isRunning(String jobKey) {
        Process p = processes.get(jobKey);
        return p != null && p.isAlive();
    }

    private void resetStaleStatus(ThreadJob job, String reason) {
        job.setStatus("STOPPED");
        job.setPid(null);
        job.setStopTime(LocalDateTime.now());
        job.setLastInfo(reason);
        jobMapper.updateById(job);
    }

    public List<ThreadLog> recentLogs(int limit) {
        return logMapper.selectList(new QueryWrapper<ThreadLog>().orderByDesc("id").last("LIMIT " + limit));
    }

    /** 取走最近一次批量启动的提示信息 */
    public String consumeBatchMessage() {
        String m = lastBatchMessage;
        lastBatchMessage = null;
        return m;
    }

    public Map<String, Object> summary() {
        List<ThreadJob> jobs = listJobs();
        int total = jobs.size();
        int running = 0;
        for (ThreadJob j : jobs) if ("RUNNING".equals(j.getStatus())) running++;
        Map<String, Object> m = new HashMap<>();
        m.put("total", total);
        m.put("running", running);
        m.put("stopped", total - running);
        return m;
    }

    /* ==================== 进程输出 ==================== */

    /** 读取某个线程进程日志的末尾若干行（记录每个线程的工作情况） */
    public List<String> outputTail(String jobKey, int lines) {
        File f = logFile(jobKey);
        List<String> out = new ArrayList<>();
        if (!f.exists()) return out;
        try (RandomAccessFile raf = new RandomAccessFile(f, "r")) {
            long len = raf.length();
            int want = Math.max(1, lines);
            int maxBytes = 64 * 1024;
            int start = (int) Math.max(0, len - maxBytes);
            raf.seek(start);
            byte[] buf = new byte[(int) (len - start)];
            raf.readFully(buf);
            String text = new String(buf, StandardCharsets.UTF_8);
            String[] all = text.split("\\r?\\n");
            int from = Math.max(0, all.length - want);
            for (int i = from; i < all.length; i++) {
                if (all[i] != null && !all[i].trim().isEmpty()) out.add(all[i]);
            }
        } catch (Exception ignored) {
        }
        return out;
    }

    /* ==================== 增删改 ==================== */

    /**
     * 新建线程配置。
     * @param job      线程定义
     * @param startNow 是否立即启动
     */
    public synchronized void create(ThreadJob job, boolean startNow) {
        validateJob(job);
        // 唯一性校验需忽略逻辑删除状态：已删除的标识允许复用
        ThreadJob exist = jobMapper.selectByKeyIgnoreLogic(job.getJobKey());
        if (exist != null) {
            if (exist.getDeleted() != null && exist.getDeleted() == 1) {
                // 逻辑删除的行仍占用唯一索引 uk_job_key，必须物理删除才能复用标识
                jobMapper.deletePhysically(exist.getId());
            } else {
                throw new IllegalArgumentException("线程标识 [" + job.getJobKey() + "] 已存在");
            }
        }
        job.setId(null);
        job.setEnabled(0);
        job.setStatus("STOPPED");
        job.setPid(null);
        job.setRunCount(0);
        job.setStartCount(0);
        job.setErrorCount(0);
        job.setDeleted(0);
        job.setLastInfo("已创建，等待启动");
        job.setCreateTime(LocalDateTime.now());
        job.setUpdateTime(LocalDateTime.now());
        job.setCreateBy(CURRENT_USER);
        job.setUpdateBy(CURRENT_USER);
        jobMapper.insert(job);
        recordLog(job, "CREATE", "新建线程 [" + job.getJobKey() + "]"
                + (job.getExecCmd() == null || job.getExecCmd().isBlank()
                   ? "（使用内置心跳脚本）" : "，执行命令: " + job.getExecCmd()));
        if (startNow) {
            startInternal(job, true);
        }
    }

    /**
     * 修改线程配置。若正在运行且执行命令发生变化，会先停后按新命令重启。
     */
    public synchronized void update(ThreadJob form) {
        validateJob(form);
        ThreadJob job = requireJob(form.getJobKey());
        boolean cmdChanged = !java.util.Objects.equals(
                nzStr(job.getExecCmd()), nzStr(form.getExecCmd()));
        boolean wasRunning = isRunning(job.getJobKey());

        job.setJobName(form.getJobName());
        job.setRemark(form.getRemark());
        job.setJobType(form.getJobType());
        job.setExecCmd(form.getExecCmd());
        jobMapper.updateById(job);

        if (cmdChanged && wasRunning) {
            // 命令变了，重启才能生效
            stopInternal(job, false);
            startInternal(job, true);
            recordLog(job, "UPDATE", "修改线程 [" + job.getJobKey() + "] 并按新命令重启");
        } else {
            recordLog(job, "UPDATE", "修改线程 [" + job.getJobKey() + "]");
        }
    }

    /**
     * 删除线程配置（逻辑删除，遵循文档 deleted 字段约定）。
     * 若正在运行会先强杀进程树，再置 deleted=1。
     */
    public synchronized void delete(String jobKey) {
        ThreadJob job = requireJob(jobKey);
        if (isRunning(jobKey) || processes.containsKey(jobKey)) {
            stopInternal(job, false);
        }
        // 逻辑删除：MP 的 @TableLogic 会把 deleteById 转成 update deleted=1
        jobMapper.deleteById(job.getId());
        recordLog(job, "DELETE", "删除线程 [" + jobKey + "]（逻辑删除）");
    }

    /**
     * 恢复被逻辑删除的线程。
     */
    public synchronized void restore(String jobKey) {
        int n = jobMapper.restore(jobKey, CURRENT_USER);
        if (n == 0) {
            throw new IllegalArgumentException("线程不存在或未被删除: " + jobKey);
        }
        ThreadJob job = new ThreadJob();
        job.setJobKey(jobKey);
        job.setJobName(jobKey);
        recordLog(job, "RESTORE", "恢复线程 [" + jobKey + "]");
    }

    /**
     * 查询已逻辑删除的线程列表（供管理界面展示/恢复）。
     */
    public List<ThreadJob> listDeleted() {
        return jobMapper.selectDeleted();
    }

    /** 校验线程定义 */
    private void validateJob(ThreadJob job) {
        String key = job.getJobKey() == null ? "" : job.getJobKey().trim();
        if (!key.matches("[A-Za-z0-9_\\-]{1,64}")) {
            throw new IllegalArgumentException("线程标识只能包含字母、数字、下划线和中划线，长度 1-64");
        }
        job.setJobKey(key);
        if (job.getJobName() == null || job.getJobName().trim().isEmpty()) {
            throw new IllegalArgumentException("任务名称不能为空");
        }
        job.setJobName(job.getJobName().trim());
        if (job.getJobType() == null || job.getJobType().trim().isEmpty()) {
            job.setJobType("While");
        }
        job.setJobType(job.getJobType().trim());
        if (job.getExecCmd() != null) {
            job.setExecCmd(job.getExecCmd().trim());
            if (job.getExecCmd().length() > 500) {
                throw new IllegalArgumentException("执行命令过长（最多 500 字符）");
            }
        }
    }

    private static String nzStr(String s) {
        return s == null ? "" : s.trim();
    }

    /**
     * 构造进程启动命令：
     * - exec_cmd 为空  -> 内置心跳脚本（wms_job_runner.bat），带 jobKey/jobName 参数
     * - exec_cmd 有值  -> 通过 cmd /c 执行用户自定义命令，支持 {jobKey} {jobName} 占位符
     */
    private ProcessBuilder buildCommand(ThreadJob job, String script) {
        String cmd = nzStr(job.getExecCmd());
        if (cmd.isEmpty()) {
            return new ProcessBuilder("cmd.exe", "/c", script, job.getJobKey(), job.getJobName());
        }
        String resolved = cmd
                .replace("{jobKey}", job.getJobKey())
                .replace("{jobName}", job.getJobName());
        // 整条命令交给 cmd /c 执行，兼容带参数的命令行
        return new ProcessBuilder("cmd.exe", "/c", resolved);
    }

    /* ==================== 内部工具 ==================== */

    private ThreadJob requireJob(String jobKey) {
        ThreadJob job = jobMapper.selectOne(new QueryWrapper<ThreadJob>().eq("job_key", jobKey));
        if (job == null) throw new IllegalArgumentException("线程不存在: " + jobKey);
        return job;
    }

    private void recordLog(ThreadJob job, String action, String info) {
        try {
            ThreadLog log = new ThreadLog();
            log.setJobKey(job.getJobKey());
            log.setJobName(job.getJobName());
            log.setAction(action);
            log.setInfo(info);
            log.setCreateTime(LocalDateTime.now());
            log.setUpdateTime(LocalDateTime.now());
            log.setCreateBy(CURRENT_USER);
            log.setUpdateBy(CURRENT_USER);
            log.setDeleted(0);
            logMapper.insert(log);
        } catch (Exception ignored) {
        }
    }

    private static int nz(Integer v) {
        return v == null ? 0 : v;
    }

    private File logFile(String jobKey) {
        return new File(new File(System.getProperty("user.dir"), "logs"), jobKey + ".log");
    }

    /** 解析心跳脚本绝对路径：内容有变化时才重写，避免读到旧/错误脚本 */
    private String resolveScript() {
        File f = new File(System.getProperty("user.dir"), "wms_job_runner.bat");
        // 纯 ASCII 内容，使用 ping 做延时（timeout 在无控制台时不可靠）
        String content =
                "@echo off\r\n" +
                "set \"JK=%~1\"\r\n" +
                "set \"JN=%~2\"\r\n" +
                "if \"%JK%\"==\"\" set \"JK=unknown\"\r\n" +
                "if \"%JN%\"==\"\" set \"JN=Job\"\r\n" +
                "set N=0\r\n" +
                ":loop\r\n" +
                "set /a N=N+1\r\n" +
                "echo [%date% %time%] [%JN%] jobKey=%JK% heartbeat#%N% running\r\n" +
                "ping -n 4 127.0.0.1 >nul\r\n" +
                "goto loop\r\n";
        try {
            if (!f.exists() || !content.equals(new String(Files.readAllBytes(f.toPath()), StandardCharsets.UTF_8))) {
                Files.writeString(f.toPath(), content, StandardCharsets.UTF_8);
            }
        } catch (Exception ignored) {
        }
        return f.getAbsolutePath();
    }

    /** 停止结果：PID + 是否确认进程已关闭 */
    public static class StopResult {
        private final String jobKey;
        private final Long pid;
        private final boolean confirmed;

        public StopResult(String jobKey, Long pid, boolean confirmed) {
            this.jobKey = jobKey;
            this.pid = pid;
            this.confirmed = confirmed;
        }

        public String getJobKey() { return jobKey; }
        public Long getPid() { return pid; }
        public boolean isConfirmed() { return confirmed; }
    }

    /**
     * 监控线程：进程存活期间，把运行情况写回数据库报表。
     * 使用定向 UPDATE（只改 status/last_info/run_count/last_run_time），
     * 避免把过期的 enabled/start_time 等字段写回去。
     */
    private class JobMonitor implements Runnable {
        private final String jobKey;
        private final long session;

        JobMonitor(String jobKey, long session) {
            this.jobKey = jobKey;
            this.session = session;
        }

        @Override
        public void run() {
            int n = 0;
            boolean stoppedByUs = false;
            try {
                while (!Thread.currentThread().isInterrupted()) {
                    Process p = processes.get(jobKey);
                    if (p == null || !p.isAlive()) break;
                    // 会话已被替换（线程被重启）则本监控线程退出
                    Long cur = sessions.get(jobKey);
                    if (cur == null || cur != session) break;

                    n++;
                    Long pid = pids.get(jobKey);
                    int beats = readHeartbeatCount(jobKey);
                    // 自定义命令没有心跳输出，用监控轮次作为"执行次数"的兜底
                    int runs = beats > 0 ? beats : n;
                    String info = beats > 0
                            ? ("PID=" + pid + " 运行中，已完成 " + beats + " 次心跳 (" + LocalDateTime.now().format(FMT) + ")")
                            : ("PID=" + pid + " 运行中，已监控 " + runs + " 次 (" + LocalDateTime.now().format(FMT) + ")");

                    UpdateWrapper<ThreadJob> uw = new UpdateWrapper<>();
                    uw.eq("job_key", jobKey)
                      .set("status", "RUNNING")
                      .set("last_info", info)
                      .set("run_count", runs)
                      .set("last_run_time", LocalDateTime.now());
                    jobMapper.update(null, uw);

                    Thread.sleep(MONITOR_INTERVAL_MS);
                }
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                stoppedByUs = true;
            } catch (Exception e) {
                // 忽略监控自身的异常
            } finally {
                if (!stoppedByUs) {
                    // 进程意外退出：记为异常
                    try {
                        ThreadJob job = jobMapper.selectOne(new QueryWrapper<ThreadJob>().eq("job_key", jobKey));
                        if (job != null && "RUNNING".equals(job.getStatus())) {
                            job.setStatus("STOPPED");
                            job.setPid(null);
                            job.setErrorCount(nz(job.getErrorCount()) + 1);
                            job.setStopTime(LocalDateTime.now());
                            job.setLastInfo("进程意外退出（PID " + pids.get(jobKey) + "），已计入异常");
                            jobMapper.updateById(job);
                            recordLog(job, "ERROR", "进程意外退出，线程已停止");
                        }
                    } catch (Exception ignored) {
                    }
                }
            }
        }

        /** 从进程日志里解析心跳次数，让报表里的"执行次数"来自真实输出 */
        private int readHeartbeatCount(String key) {
            List<String> lines = outputTail(key, 30);
            for (int i = lines.size() - 1; i >= 0; i--) {
                Matcher m = HEARTBEAT.matcher(lines.get(i));
                if (m.find()) {
                    try {
                        return Integer.parseInt(m.group(1));
                    } catch (NumberFormatException ignored) {
                    }
                }
            }
            return 0;
        }
    }
}
