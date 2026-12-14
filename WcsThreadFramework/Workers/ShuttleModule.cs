using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;
using WcsThreadFramework.Core;

namespace WcsThreadFramework.Workers
{
    /// <summary>四向车模块：任务分发线程（carDispatchThread）</summary>
    public class CarDispatchWorker : WorkerBase
    {
        private readonly DeviceTaskQueue _in;
        private readonly List<DeviceTaskQueue> _carQueues;
        private readonly DeviceTaskQueue _elevIn;   // 非小车任务转给提升机入口
        private int _rr;

        public CarDispatchWorker(DeviceTaskQueue parsed, List<DeviceTaskQueue> carQueues, DeviceTaskQueue elevIn)
            : base("carDispatchThread") { _in = parsed; _carQueues = carQueues; _elevIn = elevIn; }

        protected override async Task RunAsync(CancellationToken ct)
        {
            while (!ct.IsCancellationRequested)
            {
                if (_in.TryTake(out var t, 500, ct))
                {
                    RunCount++;
                    LastRunTime = System.DateTime.Now;
                    if (t.Target == "car" && _carQueues.Count > 0)
                    {
                        var q = _carQueues[_rr++ % _carQueues.Count];
                        Logger.Log($"[{Name}] 分发到 {q.Name}: {t}");
                        q.Enqueue(t);
                    }
                    else
                    {
                        // 提升机类任务交给提升机分发线程的入口
                        Logger.Log($"[{Name}] 转发非小车任务给提升机: {t}");
                        _elevIn.Enqueue(t);
                    }
                }
            }
        }
    }

    /// <summary>四向车模块：状态读取线程（carStatusThread）</summary>
    public class CarStatusWorker : WorkerBase
    {
        private readonly List<DeviceTaskQueue> _carQueues;
        public CarStatusWorker(List<DeviceTaskQueue> carQueues)
            : base("carStatusThread") { _carQueues = carQueues; }

        protected override async Task RunAsync(CancellationToken ct)
        {
            while (!ct.IsCancellationRequested)
            {
                RunCount++;
                LastRunTime = System.DateTime.Now;
                var loads = new List<string>();
                foreach (var q in _carQueues) loads.Add($"{q.Name}={q.Count}");
                Logger.Log($"[{Name}] 读取 {_carQueues.Count} 台小车状态（队列: {string.Join(", ", loads)}）");
                await Task.Delay(2000, ct);
            }
        }
    }

    /// <summary>四向车模块：小车任务线程 — 每台小车一个（carThread_1/2/3）</summary>
    public class CarTaskWorker : WorkerBase
    {
        private readonly DeviceTaskQueue _queue;
        public CarTaskWorker(string name, DeviceTaskQueue queue) : base(name) { _queue = queue; }

        protected override async Task RunAsync(CancellationToken ct)
        {
            while (!ct.IsCancellationRequested)
            {
                if (_queue.TryTake(out var t, 800, ct))
                {
                    RunCount++;
                    LastRunTime = System.DateTime.Now;
                    // 真实逻辑：操控这台四向车执行取货/放货/搬运
                    Logger.Log($"[{Name}] 执行任务 {t}");
                }
            }
        }
    }
}
