using System;
using System.Linq;
using System.Threading.Tasks;

namespace WmsThreadTester;

class Program
{
    private static JobManager _mgr = null!;

    static async Task Main(string[] args)
    {
        var dir = Directory.GetCurrentDirectory();
        _mgr = new JobManager(dir);
        _mgr.Load();

        if (args.Length > 0 && args[0] == "--demo")
        {
            int secs = args.Length > 1 && int.TryParse(args[1], out var s) ? s : 8;
            await Demo(secs);
            return;
        }

        await Interactive();
    }

    // ============================ 演示模式（可无交互运行，便于验证） ============================
    static async Task Demo(int secs)
    {
        Console.WriteLine($"=== 演示模式：启动全部线程，运行约 {secs} 秒 ===");
        _mgr.StartAll();
        for (int elapsed = 0; elapsed < secs; elapsed += 2)
        {
            await Task.Delay(2000);
            PrintTable();
        }
        Console.WriteLine("=== 停止全部（验证进程树被杀） ===");
        _mgr.StopAll();
        await Task.Delay(500);
        PrintTable();
        Console.WriteLine("演示结束。运行日志见 logs/ 目录。");
    }

    // ============================ 交互模式 ============================
    static async Task Interactive()
    {
        Console.WriteLine("WMS 线程控制测试工具 (C#)  —  当前目录: " + Directory.GetCurrentDirectory());
        Console.WriteLine("命令: start <key> | stop <key> | startall | stopall | status | add | del <key> | quit");
        PrintTable();
        while (true)
        {
            Console.Write("\n> ");
            var line = Console.ReadLine();
            if (line == null) break;
            var parts = line.Trim().Split(' ', StringSplitOptions.RemoveEmptyEntries);
            if (parts.Length == 0) continue;
            var cmd = parts[0].ToLower();
            try
            {
                switch (cmd)
                {
                    case "start": if (parts.Length > 1) _mgr.Start(parts[1]); break;
                    case "stop": if (parts.Length > 1) _mgr.Stop(parts[1]); break;
                    case "startall": _mgr.StartAll(); break;
                    case "stopall": _mgr.StopAll(); break;
                    case "status": case "ls": PrintTable(); break;
                    case "add": AddJob(); break;
                    case "del": if (parts.Length > 1) { _mgr.Stop(parts[1]); _mgr.Remove(parts[1]); } break;
                    case "quit": case "exit": _mgr.StopAll(); return;
                    default: Console.WriteLine("未知命令"); break;
                }
            }
            catch (Exception ex) { Console.WriteLine("错误: " + ex.Message); }
            if (cmd is not "status" and not "ls") PrintTable();
        }
    }

    static void AddJob()
    {
        Console.Write("jobKey: "); var key = Console.ReadLine()?.Trim();
        if (string.IsNullOrWhiteSpace(key)) return;
        Console.Write("jobName: "); var name = Console.ReadLine()?.Trim() ?? key;
        Console.Write("type (Detection/Process): "); var type = Console.ReadLine()?.Trim() ?? "Detection";
        Console.Write("command (可为空): "); var command = Console.ReadLine()?.Trim();
        Console.Write("intervalSeconds (Detection 用, 默认5): "); int.TryParse(Console.ReadLine(), out var iv);
        var job = new Job
        {
            JobKey = key,
            JobName = name,
            JobType = type,
            Command = string.IsNullOrWhiteSpace(command) ? null : command,
            IntervalSeconds = iv <= 0 ? 5 : iv,
            Enabled = true
        };
        _mgr.Add(job);
        Console.WriteLine("已添加（未启动，用 start 启动）");
    }

    static void PrintTable()
    {
        Console.WriteLine();
        Console.WriteLine($"{"KEY",-14}{"NAME",-16}{"TYPE",-10}{"STATUS",-9}{"PID",-8}{"RUNS",-6}{"ERR",-5} LAST");
        Console.WriteLine(new string('-', 70));
        foreach (var j in _mgr.Jobs)
            Console.WriteLine($"{j.JobKey,-14}{j.JobName,-16}{j.JobType,-10}{j.Status,-9}{(j.Pid?.ToString() ?? "-"),-8}{j.RunCount,-6}{j.ErrorCount,-5} {j.LastInfo}");
        Console.WriteLine();
    }
}
