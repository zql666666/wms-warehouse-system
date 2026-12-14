using System.Diagnostics;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace WmsThreadTester;

/// <summary>
/// 线程管理器（单实例）。
/// - Detection：进程内后台 Task，按间隔周期执行“检测”（可外挂命令），停止即取消 Task。
/// - Process  ：拉起外部 cmd 进程（可常驻），停止用 taskkill /F /T 杀整棵树。
/// </summary>
public class JobManager
{
    private readonly string _baseDir;
    private readonly string _configPath;
    private readonly string _logDir;
    private readonly List<Job> _jobs = new();
    private readonly Dictionary<string, CancellationTokenSource> _detCts = new();
    private readonly Dictionary<string, Task> _detTasks = new();
    private readonly Dictionary<string, Process> _proc = new();
    private readonly Dictionary<string, Task> _monTasks = new();
    private readonly object _lock = new();

    public JobManager(string baseDir)
    {
        _baseDir = baseDir;
        _configPath = Path.Combine(baseDir, "threads.json");
        _logDir = Path.Combine(baseDir, "logs");
        Directory.CreateDirectory(_logDir);
    }

    public IReadOnlyList<Job> Jobs => _jobs;

    // ============================ 配置读写 ============================
    public void Load()
    {
        if (File.Exists(_configPath))
        {
            var json = File.ReadAllText(_configPath);
            var list = JsonSerializer.Deserialize<List<Job>>(json, JsonOpts());
            if (list != null) { _jobs.Clear(); _jobs.AddRange(list); }
        }
        if (_jobs.Count == 0)
        {
            _jobs.Add(new Job { JobKey = "ping_detect", JobName = "网关连通性检测", JobType = "Detection", Command = "ping -n 1 127.0.0.1", IntervalSeconds = 3 });
            _jobs.Add(new Job { JobKey = "dir_watch", JobName = "目录心跳检测", JobType = "Detection", Command = "", IntervalSeconds = 5 });
            _jobs.Add(new Job { JobKey = "worker_proc", JobName = "常驻工作进程", JobType = "Process", Command = "", IntervalSeconds = 0 });
            Save();
        }
    }

    public void Save()
    {
        var json = JsonSerializer.Serialize(_jobs, JsonOpts());
        File.WriteAllText(_configPath, json);
    }

    private static JsonSerializerOptions JsonOpts() => new()
    {
        WriteIndented = true,
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase
    };

    public Job? Get(string key) => _jobs.FirstOrDefault(j => j.JobKey == key);

    public void Add(Job job)
    {
        lock (_lock)
        {
            if (_jobs.Any(j => j.JobKey == job.JobKey))
                throw new InvalidOperationException("jobKey 已存在: " + job.JobKey);
            _jobs.Add(job);
        }
        Save();
    }

    public void Remove(string key)
    {
        lock (_lock) { _jobs.RemoveAll(j => j.JobKey == key); }
        Save();
    }

    // ============================ 启停 ============================
    public void Start(string key)
    {
        var job = Get(key) ?? throw new InvalidOperationException("未找到线程: " + key);
        lock (_lock)
        {
            if (IsRunning(key)) return;
            job.Status = "RUNNING";
            job.StartTime = DateTime.Now;
            job.StopTime = null;
            job.RunCount = 0;
            job.StartCount++;
            job.LastInfo = "已启动";
            if (job.JobType == "Process") StartProcess(job);
            else StartDetection(job);
        }
        Log(job, "==> START");
    }

    public void Stop(string key)
    {
        var job = Get(key);
        if (job == null) return;
        lock (_lock)
        {
            if (job.JobType == "Process") StopProcess(job);
            else StopDetection(job);
            job.Status = "STOPPED";
            job.StopTime = DateTime.Now;
            job.Pid = null;
            job.LastInfo = "已停止";
        }
        Log(job, "==> STOP");
    }

    public void StartAll()
    {
        foreach (var j in _jobs.ToList())
            if (j.Enabled) Start(j.JobKey);
    }

    public void StopAll()
    {
        foreach (var j in _jobs.ToList())
            Stop(j.JobKey);
    }

    public bool IsRunning(string key)
    {
        var job = Get(key);
        if (job == null) return false;
        return job.JobType == "Process" ? _proc.ContainsKey(key) : _detCts.ContainsKey(key);
    }

    // ====================== Detection：进程内周期检测线程 ======================
    private void StartDetection(Job job)
    {
        var cts = new CancellationTokenSource();
        _detCts[job.JobKey] = cts;
        _detTasks[job.JobKey] = Task.Run(async () => await DetectionLoop(job, cts.Token));
    }

    private void StopDetection(Job job)
    {
        if (_detCts.TryGetValue(job.JobKey, out var cts))
        {
            cts.Cancel();
            _detCts.Remove(job.JobKey);
        }
    }

    private async Task DetectionLoop(Job job, CancellationToken token)
    {
        try
        {
            while (!token.IsCancellationRequested)
            {
                int exit = 0;
                if (!string.IsNullOrWhiteSpace(job.Command))
                    exit = RunOneShot(job.Command, job);
                job.RunCount++;
                if (exit != 0)
                {
                    job.ErrorCount++;
                    job.LastInfo = $"第{job.RunCount}次检测失败(退出码{exit})";
                }
                else
                {
                    job.LastInfo = $"第{job.RunCount}次检测完成";
                }
                try { await Task.Delay(job.IntervalSeconds * 1000, token); }
                catch (OperationCanceledException) { break; }
            }
        }
        catch (OperationCanceledException) { }
    }

    /// <summary>执行一次外部命令（用于 Detection 的每次检测），返回退出码</summary>
    private int RunOneShot(string cmd, Job job)
    {
        try
        {
            var psi = new ProcessStartInfo("cmd.exe", "/c " + cmd)
            {
                RedirectStandardOutput = true,
                RedirectStandardError = true,
                UseShellExecute = false,
                CreateNoWindow = true
            };
            using var p = Process.Start(psi)!;
            p.OutputDataReceived += (s, e) => { if (e.Data != null) Log(job, e.Data); };
            p.ErrorDataReceived += (s, e) => { if (e.Data != null) Log(job, "[ERR] " + e.Data); };
            p.BeginOutputReadLine();
            p.BeginErrorReadLine();
            p.WaitForExit();
            return p.ExitCode;
        }
        catch (Exception ex)
        {
            Log(job, "[EX] " + ex.Message);
            return -1;
        }
    }

    // ====================== Process：外部常驻进程 ======================
    private void StartProcess(Job job)
    {
        var cmd = string.IsNullOrWhiteSpace(job.Command)
            ? "for /l %i in (0) do @(echo [%time%] heartbeat & ping -n 4 127.0.0.1 >nul)"
            : job.Command.Replace("{jobKey}", job.JobKey).Replace("{jobName}", job.JobName);

        var psi = new ProcessStartInfo("cmd.exe", "/c " + cmd)
        {
            RedirectStandardOutput = true,
            RedirectStandardError = true,
            UseShellExecute = false,
            CreateNoWindow = true
        };
        var proc = Process.Start(psi)!;
        proc.OutputDataReceived += (s, e) => { if (e.Data != null) Log(job, e.Data); };
        proc.ErrorDataReceived += (s, e) => { if (e.Data != null) Log(job, "[ERR] " + e.Data); };
        proc.BeginOutputReadLine();
        proc.BeginErrorReadLine();
        job.Pid = proc.Id;
        _proc[job.JobKey] = proc;

        // 监控：若进程非用户主动停止而退出，则标记异常
        _monTasks[job.JobKey] = Task.Run(async () =>
        {
            await proc.WaitForExitAsync();
            lock (_lock)
            {
                if (job.Status == "RUNNING")
                {
                    job.Status = "STOPPED";
                    job.ErrorCount++;
                    job.LastInfo = "进程意外退出";
                    job.Pid = null;
                }
                _proc.Remove(job.JobKey);
                _monTasks.Remove(job.JobKey);
            }
        });
    }

    private void StopProcess(Job job)
    {
        if (_proc.TryGetValue(job.JobKey, out var proc))
        {
            try { if (proc.Id != 0) KillTree(proc.Id); } catch { }
            try { if (!proc.HasExited) proc.Kill(true); } catch { }
            _proc.Remove(job.JobKey);
        }
    }

    /// <summary>杀掉进程及其整棵子树（等价 Java 版 taskkill /F /T）</summary>
    private static void KillTree(int pid)
    {
        try
        {
            var psi = new ProcessStartInfo("taskkill", $"/F /T /PID {pid}")
            {
                CreateNoWindow = true,
                WindowStyle = ProcessWindowStyle.Hidden
            };
            using var p = Process.Start(psi);
            p?.WaitForExit(5000);
        }
        catch { }
    }

    // ============================ 日志 ============================
    public void Log(Job job, string line)
    {
        try
        {
            var f = Path.Combine(_logDir, job.JobKey + ".log");
            File.AppendAllText(f, $"[{DateTime.Now:yyyy-MM-dd HH:mm:ss}] {line}\r\n");
        }
        catch { }
    }
}
