using System.Threading;
using System.Threading.Tasks;
using WcsThreadFramework.Core;

namespace WcsThreadFramework.Workers
{
    /// <summary>调度层：主调度线程（WCS scheduler）</summary>
    public class SchedulerWorker : WorkerBase
    {
        private readonly DeviceTaskQueue _out;
        public SchedulerWorker(DeviceTaskQueue outQ) : base("WCS-Scheduler") { _out = outQ; }

        protected override async Task RunAsync(CancellationToken ct)
        {
            int i = 0;
            while (!ct.IsCancellationRequested)
            {
                i++;
                RunCount++;
                LastRunTime = System.DateTime.Now;
                // 真实逻辑：检查任务、分配车辆、规划道路、推进任务阶段
                var t = new DeviceTask
                {
                    Target = (i % 3 == 0) ? "elevator" : "car",
                    Payload = $"move#{i}"
                };
                _out.Enqueue(t);
                Logger.Log($"[{Name}] 派发任务 {t}");
                await Task.Delay(2000, ct);
            }
        }
    }

    /// <summary>调度层：快照读取线程（WCS snapshot reader）</summary>
    public class SnapshotReaderWorker : WorkerBase
    {
        public SnapshotReaderWorker() : base("WCS-SnapshotReader") { }
        protected override async Task RunAsync(CancellationToken ct)
        {
            while (!ct.IsCancellationRequested)
            {
                RunCount++;
                LastRunTime = System.DateTime.Now;
                // 真实逻辑：读 Redis 现场状态、WMS 任务与库存，并回写
                Logger.Log($"[{Name}] 读取 Redis/WMS 现场状态并回写");
                await Task.Delay(3000, ct);
            }
        }
    }

    /// <summary>调度层：命令发送线程（WCS TCP sender -> PLC）</summary>
    public class TcpSenderWorker : WorkerBase
    {
        public TcpSenderWorker() : base("WCS-TcpSender") { }
        protected override async Task RunAsync(CancellationToken ct)
        {
            while (!ct.IsCancellationRequested)
            {
                RunCount++;
                LastRunTime = System.DateTime.Now;
                // 真实逻辑：把车辆/提升机命令发给 PLC，处理断线重连
                Logger.Log($"[{Name}] 发送命令到 PLC（断线自动重连）");
                await Task.Delay(1500, ct);
            }
        }
    }
}
