using System.Text.Json.Serialization;

namespace WmsThreadTester;

/// <summary>
/// 一个“线程”的配置与运行时状态。
/// 对应原 Java 版 wms_thread_job 表的核心字段，便于以后对接。
/// </summary>
public class Job
{
    // ---- 持久化配置 ----
    public string JobKey { get; set; } = "";
    public string JobName { get; set; } = "";
    /// <summary>Detection = 进程内周期检测线程；Process = 拉起外部进程（常驻）</summary>
    public string JobType { get; set; } = "Detection";
    /// <summary>Process 类型用：外部命令；为空则跑内置心跳循环</summary>
    public string? Command { get; set; }
    /// <summary>Detection 类型用：检测间隔（秒）</summary>
    public int IntervalSeconds { get; set; } = 5;
    public bool Enabled { get; set; } = true;

    // ---- 运行时状态（不写入配置） ----
    [JsonIgnore] public string Status { get; set; } = "STOPPED";
    [JsonIgnore] public int? Pid { get; set; }
    [JsonIgnore] public int RunCount { get; set; }
    [JsonIgnore] public int StartCount { get; set; }
    [JsonIgnore] public int ErrorCount { get; set; }
    [JsonIgnore] public DateTime? StartTime { get; set; }
    [JsonIgnore] public DateTime? StopTime { get; set; }
    [JsonIgnore] public string LastInfo { get; set; } = "";
}
