using System;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace WcsThreadFramework.Core
{
    /// <summary>
    /// 线程（worker）注册表 + 按名字控制的入口。
    /// 这是整个框架的“控制面”：外部（控制台 / HTTP / 你们的 WCS）只跟它打交道，
    /// 通过线程名即可启停、查询，而不关心具体是哪条线程。
    /// </summary>
    public class WorkerHost
    {
        private readonly Dictionary<string, WorkerBase> _workers =
            new(StringComparer.OrdinalIgnoreCase);

        public void Register(WorkerBase w) => _workers[w.Name] = w;

        public IEnumerable<WorkerBase> All => _workers.Values;

        public bool Start(string name)
        {
            if (_workers.TryGetValue(name, out var w)) { w.Start(); return true; }
            return false;
        }

        public bool Stop(string name)
        {
            if (_workers.TryGetValue(name, out var w)) { w.Stop(); return true; }
            return false;
        }

        public void StartAll() { foreach (var w in _workers.Values) w.Start(); }
        public void StopAll() { foreach (var w in _workers.Values) w.Stop(); }

        public List<WorkerStatus> Snapshot()
        {
            var r = new List<WorkerStatus>();
            foreach (var w in _workers.Values)
                r.Add(new WorkerStatus
                {
                    Name = w.Name,
                    State = w.State,
                    RunCount = w.RunCount,
                    LastRunTime = w.LastRunTime
                });
            return r;
        }
    }

    public class WorkerStatus
    {
        public string Name { get; set; }
        public string State { get; set; }
        public int RunCount { get; set; }
        public DateTime? LastRunTime { get; set; }
    }
}
