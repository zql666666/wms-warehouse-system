using System.Threading;
using System.Threading.Tasks;

namespace WcsThreadFramework.Core
{
    /// <summary>
    /// 所有线程（worker）的基类。
    /// 每个 worker 在进程内以 Task 运行，用 CancellationToken 干净地启/停，
    /// 并对外暴露 Name / State / RunCount / LastRunTime —— 这就是“按线程名控制”的数据面。
    /// </summary>
    public abstract class WorkerBase
    {
        private CancellationTokenSource _cts;
        private Task _loop;

        public string Name { get; }

        protected WorkerBase(string name) { Name = name; }

        public bool Running => _loop != null && !_loop.IsCompleted && !_loop.IsFaulted;
        public string State => Running ? "RUNNING" : "STOPPED";
        public int RunCount { get; protected set; }
        public System.DateTime? LastRunTime { get; protected set; }

        public void Start()
        {
            if (Running) return;
            _cts = new CancellationTokenSource();
            var token = _cts.Token;
            _loop = Task.Run(async () =>
            {
                try { await RunAsync(token); }
                catch (System.OperationCanceledException) { /* 正常退出 */ }
                catch (System.Exception ex) { Logger.Log($"[{Name}] 异常: {ex.Message}"); }
            });
            Logger.Log($"[{Name}] 已启动");
        }

        public void Stop()
        {
            if (!Running) return;
            try { _cts.Cancel(); _loop.Wait(2000); }
            catch { /* 超时也强制结束 */ }
            _loop = null;
            OnStop();
            Logger.Log($"[{Name}] 已停止");
        }

        protected virtual void OnStop() { }

        protected abstract Task RunAsync(CancellationToken ct);
    }
}
