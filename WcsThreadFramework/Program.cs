using System;
using System.Collections.Generic;
using WcsThreadFramework.Core;
using WcsThreadFramework.Workers;

namespace WcsThreadFramework
{
    class Program
    {
        static void Main(string[] args)
        {
            var host = BuildHost();
            host.StartAll();

            if (Array.Exists(args, a => a == "--http"))
            {
                var api = new ControlApi(host, "http://localhost:8082/");
                api.Start();
                Logger.Log("HTTP 控制接口已启动: http://localhost:8082/  (例: /api/start?name=carThread_1)");
            }

            Logger.Log("已全部启动。可用命令：status / start <名字> / stop <名字> / startall / stopall / exit");
            while (true)
            {
                var line = Console.ReadLine();
                if (line == null) break;
                var parts = line.Trim().Split(' ');
                var cmd = parts[0].ToLower();
                if (cmd == "exit") break;
                else if (cmd == "status") Print(host);
                else if (cmd == "stop" && parts.Length > 1)
                    Logger.Log(host.Stop(parts[1]) ? $"已停止 {parts[1]}" : "未找到该线程");
                else if (cmd == "start" && parts.Length > 1)
                    Logger.Log(host.Start(parts[1]) ? $"已启动 {parts[1]}" : "未找到该线程");
                else if (cmd == "stopall") { host.StopAll(); Logger.Log("全部停止"); }
                else if (cmd == "startall") { host.StartAll(); Logger.Log("全部启动"); }
                else Logger.Log("未知命令");
            }
            host.StopAll();
            Logger.Log("已退出。");
        }

        /// <summary>
        /// 按文档的线程清单，把每一层、每一台设备的线程都注册进 WorkerHost。
        /// 队列(device task queue)就是文档里“每设备一个任务队列”的具象化。
        /// </summary>
        static WorkerHost BuildHost()
        {
            var schedulerOut = new DeviceTaskQueue("schedulerOut");
            var connectOut = new DeviceTaskQueue("connectOut");
            var parsed = new DeviceTaskQueue("parsed");
            var elevIn = new DeviceTaskQueue("elevIn");

            var carQueues = new List<DeviceTaskQueue>
            {
                new("carThread_1"), new("carThread_2"), new("carThread_3")
            };
            var elevQueues = new List<DeviceTaskQueue>
            {
                new("ElevatorWorker_1")
            };

            var host = new WorkerHost();
            // 调度层
            host.Register(new SchedulerWorker(schedulerOut));
            host.Register(new SnapshotReaderWorker());
            host.Register(new TcpSenderWorker());
            // 控制层
            host.Register(new ConnectWorker(schedulerOut, connectOut));
            host.Register(new HandleJsonWorker(connectOut, parsed));
            // 四向车模块
            host.Register(new CarDispatchWorker(parsed, carQueues, elevIn));
            host.Register(new CarStatusWorker(carQueues));
            foreach (var q in carQueues) host.Register(new CarTaskWorker(q.Name, q));
            // 提升机模块
            host.Register(new ElevatorDispatchWorker(elevIn, elevQueues));
            host.Register(new ElevatorStatusWorker(elevQueues));
            foreach (var q in elevQueues) host.Register(new ElevatorWorker(q.Name, q));
            // 扫码枪模块
            host.Register(new CameraReaderWorker());

            return host;
        }

        static void Print(WorkerHost host)
        {
            foreach (var w in host.All)
                Logger.Log($"{w.Name,-22} {w.State,-8} runs={w.RunCount,-4} last={w.LastRunTime:HH:mm:ss}");
        }
    }
}
