namespace WcsThreadFramework.Core
{
    /// <summary>
    /// 极简日志：控制台输出，可改成写文件 / 进 Redis。
    /// </summary>
    public static class Logger
    {
        private static readonly object _lock = new();
        public static void Log(string msg)
        {
            var line = $"[{DateTime.Now:HH:mm:ss}] {msg}";
            lock (_lock)
            {
                Console.WriteLine(line);
            }
        }
    }
}
