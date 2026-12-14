using System;
using System.Collections.Generic;
using System.IO;
using System.Net;
using System.Text;
using System.Text.Json;
using System.Threading.Tasks;
using WmsThreadTester;

namespace WmsThreadTester.Web;

/// <summary>
/// 自托管 Web 报表测试台：复用 JobManager 核心，浏览器打开即为“报表形式”控制界面。
/// 不需要任何 GUI 工作负载（WinForms/WPF 在本环境装不了），双击 exe 即跑。
/// </summary>
class Program
{
    private static JobManager _mgr = null!;
    private static readonly JsonSerializerOptions JsonOpt = new()
    {
        WriteIndented = false,
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase
    };

    private const int Port = 8081;

    static async Task Main()
    {
        var dir = Directory.GetCurrentDirectory();
        _mgr = new JobManager(dir);
        _mgr.Load();

        var prefix = $"http://localhost:{Port}/";
        var listener = new HttpListener();
        try
        {
            listener.Prefixes.Add(prefix);
            listener.Start();
        }
        catch (HttpListenerException ex)
        {
            Console.WriteLine($"无法监听 {prefix}：{ex.Message}");
            Console.WriteLine("若是权限问题，请以管理员身份运行，或先执行：");
            Console.WriteLine($"  netsh http add urlacl url={prefix} user=Everyone");
            return;
        }

        Console.WriteLine($"WMS 线程控制 Web 测试台已启动： http://localhost:{Port}/");
        Console.WriteLine("浏览器打开上面的地址即可看到报表界面；按 Ctrl+C 退出。");

        // 自动打开浏览器
        try { System.Diagnostics.Process.Start(new System.Diagnostics.ProcessStartInfo(prefix) { UseShellExecute = true }); }
        catch { }

        Console.CancelKeyPress += (s, e) =>
        {
            e.Cancel = true;
            _mgr.StopAll();
            listener.Stop();
            Environment.Exit(0);
        };

        while (true)
        {
            try
            {
                var ctx = await listener.GetContextAsync();
                _ = Task.Run(() => Handle(ctx));
            }
            catch (Exception) when (listener.IsListening == false) { break; }
            catch { }
        }
    }

    static async Task Handle(HttpListenerContext ctx)
    {
        var req = ctx.Request;
        var res = ctx.Response;
        try
        {
            var path = req.Url!.AbsolutePath;
            if (path == "/" || path == "/index.html")
            {
                await SendFile(res, Path.Combine(Directory.GetCurrentDirectory(), "index.html"), "text/html; charset=utf-8");
            }
            else if (path.StartsWith("/api/", StringComparison.OrdinalIgnoreCase))
            {
                await Api(res, path, req);
            }
            else
            {
                res.StatusCode = 404;
            }
        }
        catch (Exception ex)
        {
            res.StatusCode = 500;
            await WriteText(res, "error: " + ex.Message);
        }
        finally
        {
            try { res.Close(); } catch { }
        }
    }

    static async Task Api(HttpListenerResponse res, string path, HttpListenerRequest req)
    {
        switch (path.ToLowerInvariant())
        {
            case "/api/jobs":
                var views = new List<object>();
                foreach (var j in _mgr.Jobs) views.Add(ToView(j));
                await WriteJson(res, views);
                return;

            case "/api/startall":
                _mgr.StartAll();
                await WriteJson(res, new { ok = true });
                return;

            case "/api/stopall":
                _mgr.StopAll();
                await WriteJson(res, new { ok = true });
                return;

            case "/api/start":
            case "/api/stop":
            case "/api/del":
                var key = req.QueryString["key"] ?? "";
                if (path == "/api/start") _mgr.Start(key);
                else if (path == "/api/stop") _mgr.Stop(key);
                else { _mgr.Stop(key); _mgr.Remove(key); }
                await WriteJson(res, new { ok = true, key });
                return;

            case "/api/add":
                using (var sr = new StreamReader(req.InputStream, req.ContentEncoding))
                {
                    var body = await sr.ReadToEndAsync();
                    var dto = JsonSerializer.Deserialize<JobDto>(body, JsonOpt);
                    if (dto != null)
                    {
                        var job = new Job
                        {
                            JobKey = dto.JobKey,
                            JobName = dto.JobName,
                            JobType = dto.JobType,
                            Command = string.IsNullOrWhiteSpace(dto.Command) ? null : dto.Command,
                            IntervalSeconds = dto.IntervalSeconds > 0 ? dto.IntervalSeconds : 5,
                            Enabled = true
                        };
                        _mgr.Add(job);
                    }
                }
                await WriteJson(res, new { ok = true });
                return;

            case "/api/log":
                var k = req.QueryString["key"] ?? "";
                var f = Path.Combine(Directory.GetCurrentDirectory(), "logs", k + ".log");
                var log = File.Exists(f) ? string.Join("\n", Tail(File.ReadAllLines(f), 300)) : "(无日志)";
                await WriteText(res, log);
                return;

            default:
                res.StatusCode = 404;
                return;
        }
    }

    static object ToView(Job j) => new
    {
        j.JobKey,
        j.JobName,
        j.JobType,
        j.Command,
        j.IntervalSeconds,
        j.Enabled,
        j.Status,
        j.Pid,
        j.RunCount,
        j.StartCount,
        j.ErrorCount,
        startTime = j.StartTime?.ToString("yyyy-MM-dd HH:mm:ss"),
        stopTime = j.StopTime?.ToString("yyyy-MM-dd HH:mm:ss"),
        j.LastInfo
    };

    static string[] Tail(string[] lines, int n) =>
        lines.Length > n ? lines.Skip(lines.Length - n).ToArray() : lines;

    static async Task SendFile(HttpListenerResponse res, string path, string contentType)
    {
        if (!File.Exists(path)) { res.StatusCode = 404; return; }
        var bytes = await File.ReadAllBytesAsync(path);
        res.ContentType = contentType;
        await res.OutputStream.WriteAsync(bytes, 0, bytes.Length);
    }

    static async Task WriteJson(HttpListenerResponse res, object o)
    {
        var s = JsonSerializer.Serialize(o, JsonOpt);
        await WriteText(res, s, "application/json; charset=utf-8");
    }

    static async Task WriteText(HttpListenerResponse res, string text, string contentType = "text/plain; charset=utf-8")
    {
        res.ContentType = contentType;
        var bytes = Encoding.UTF8.GetBytes(text);
        await res.OutputStream.WriteAsync(bytes, 0, bytes.Length);
    }
}

class JobDto
{
    public string JobKey { get; set; } = "";
    public string JobName { get; set; } = "";
    public string JobType { get; set; } = "";
    public string? Command { get; set; }
    public int IntervalSeconds { get; set; }
}
