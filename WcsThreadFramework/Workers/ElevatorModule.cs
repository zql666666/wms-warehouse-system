using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;
using WcsThreadFramework.Core;

namespace WcsThreadFramework.Workers
{
    /// <summary>提升机模块：任务分发线程（ElevatorDispatchThread）</summary>
    public class ElevatorDispatchWorker : WorkerBase
    {
        private readonly DeviceTaskQueue _in;
        private readonly List<DeviceTaskQueue> _elevQueues;
        public ElevatorDispatchWorker(DeviceTaskQueue elevIn, List<DeviceTaskQueue> elevQueues)
            : base("ElevatorDispatchThread") { _in = elevIn; _elevQueues = elevQueues; }

        protected override async Task RunAsync(CancellationToken ct)
        {
            while (!ct.IsCancellationRequested)
            {
                if (_in.TryTake(out var t, 500, ct))
                {
                    RunCount++;
                    LastRunTime = System.DateTime.Now;
                    if (_elevQueues.Count > 0)
                    {
                        _elevQueues[0].Enqueue(t);
                        Logger.Log($"[{Name}] 分发到提升机: {t}");
                    }
                }
            }
        }
    }

    /// <summary>提升机模块：状态读取线程（ElevatorStatusThread）</summary>
    public class ElevatorStatusWorker : WorkerBase
    {
        private readonly List<DeviceTaskQueue> _elevQueues;
        public ElevatorStatusWorker(List<DeviceTaskQueue> elevQueues)
            : base("ElevatorStatusThread") { _elevQueues = elevQueues; }

        protected override async Task RunAsync(CancellationToken ct)
        {
            while (!ct.IsCancellationRequested)
            {
                RunCount++;
                LastRunTime = System.DateTime.Now;
                Logger.Log($"[{Name}] 读取 {_elevQueues.Count} 台提升机状态");
                await Task.Delay(2000, ct);
            }
        }
    }

    /// <summary>提升机模块：提升机任务线程 — 每台提升机一个（ElevatorWorker_1）</summary>
    public class ElevatorWorker : WorkerBase
    {
        private readonly DeviceTaskQueue _queue;
        public ElevatorWorker(string name, DeviceTaskQueue queue) : base(name) { _queue = queue; }

        protected override async Task RunAsync(CancellationToken ct)
        {
            while (!ct.IsCancellationRequested)
            {
                if (_queue.TryTake(out var t, 800, ct))
                {
                    RunCount++;
                    LastRunTime = System.DateTime.Now;
                    // 真实逻辑：驱动提升机执行升降/换层
                    Logger.Log($"[{Name}] 执行任务 {t}");
                }
            }
        }
    }
}
