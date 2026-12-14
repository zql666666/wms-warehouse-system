using System.Threading;
using System.Threading.Tasks;
using WcsThreadFramework.Core;

namespace WcsThreadFramework.Workers
{
    /// <summary>控制层：连接线程（connectThread）— 接收调度层发来的任务</summary>
    public class ConnectWorker : WorkerBase
    {
        private readonly DeviceTaskQueue _in;
        private readonly DeviceTaskQueue _out;
        public ConnectWorker(DeviceTaskQueue inbound, DeviceTaskQueue received)
            : base("connectThread") { _in = inbound; _out = received; }

        protected override async Task RunAsync(CancellationToken ct)
        {
            while (!ct.IsCancellationRequested)
            {
                if (_in.TryTake(out var t, 500, ct))
                {
                    RunCount++;
                    LastRunTime = System.DateTime.Now;
                    Logger.Log($"[{Name}] 收到调度层任务 {t}");
                    _out.Enqueue(t);
                }
            }
        }
    }

    /// <summary>控制层：处理数据线程（handleJsonThread）— 解析任务并封装成设备类</summary>
    public class HandleJsonWorker : WorkerBase
    {
        private readonly DeviceTaskQueue _in;
        private readonly DeviceTaskQueue _out;
        public HandleJsonWorker(DeviceTaskQueue received, DeviceTaskQueue parsed)
            : base("handleJsonThread") { _in = received; _out = parsed; }

        protected override async Task RunAsync(CancellationToken ct)
        {
            while (!ct.IsCancellationRequested)
            {
                if (_in.TryTake(out var t, 500, ct))
                {
                    RunCount++;
                    LastRunTime = System.DateTime.Now;
                    // 真实逻辑：把 JSON 任务解析、封装成小车/提升机可用的类
                    Logger.Log($"[{Name}] 解析并封装任务: {t}");
                    _out.Enqueue(t);
                }
            }
        }
    }
}
