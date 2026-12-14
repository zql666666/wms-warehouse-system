using System.Threading;
using System.Threading.Tasks;
using WcsThreadFramework.Core;

namespace WcsThreadFramework.Workers
{
    /// <summary>扫码枪模块：camera-reader — 一个线程通过异步 IO 控制所有扫码枪</summary>
    public class CameraReaderWorker : WorkerBase
    {
        public CameraReaderWorker() : base("camera-reader") { }

        protected override async Task RunAsync(CancellationToken ct)
        {
            while (!ct.IsCancellationRequested)
            {
                RunCount++;
                LastRunTime = System.DateTime.Now;
                // 真实逻辑：异步 IO 轮询所有扫码枪，读取条码并上报
                Logger.Log($"[{Name}] 异步IO轮询所有扫码枪");
                await Task.Delay(1000, ct);
            }
        }
    }
}
