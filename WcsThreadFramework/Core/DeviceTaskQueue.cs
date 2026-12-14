using System.Collections.Concurrent;
using System.Collections.Generic;

namespace WcsThreadFramework.Core
{
    /// <summary>
    /// 设备任务对象（被派发的最小单元）。
    /// Target 决定它去哪台设备（car / elevator），Payload 是具体内容。
    /// </summary>
    public class DeviceTask
    {
        public string Target { get; set; }   // "car" / "elevator"
        public string Payload { get; set; }
        public override string ToString() => $"Task->{Target}:{Payload}";
    }

    /// <summary>
    /// 每台设备一条任务队列（生产者-消费者）。
    /// 对应文档里“每个小车都拥有一个任务队列”。
    /// </summary>
    public class DeviceTaskQueue
    {
        private readonly BlockingCollection<DeviceTask> _q =
            new(new ConcurrentQueue<DeviceTask>());

        public string Name { get; }

        public DeviceTaskQueue(string name) { Name = name; }

        public void Enqueue(DeviceTask t) => _q.Add(t);

        /// <summary>超时或取消时抛 OperationCanceledException，由 worker 捕获后退出。</summary>
        public bool TryTake(out DeviceTask t, int millis, System.Threading.CancellationToken ct)
            => _q.TryTake(out t, millis, ct);

        public int Count => _q.Count;
    }
}
