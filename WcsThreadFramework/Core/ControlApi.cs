using System;
using System.Net;
using System.Text;
using System.Threading;
using System.Threading.Tasks;

namespace WcsThreadFramework.Core
{
    /// <summary>
    /// 按线程名控制的 HTTP 接口 + 可视报表页。
    /// 浏览器打开根路径 / 即看到报表，点按钮即可按名字启停线程。
    /// 本地首次跑如需管理员权限绑定端口，执行一次：
    ///   netsh http add urlacl url=http://localhost:8082/ user=Everyone
    /// </summary>
    public class ControlApi
    {
        private readonly WorkerHost _host;
        private readonly HttpListener _listener = new();
        private readonly CancellationTokenSource _cts = new();

        public ControlApi(WorkerHost host, string prefix)
        {
            _host = host;
            _listener.Prefixes.Add(prefix);
        }

        public void Start()
        {
            _listener.Start();
            Logger.Log("HTTP 控制面板已启动，浏览器打开根路径 / 即可（示例接口 /api/start?name=carThread_1）");
            Task.Run(async () =>
            {
                while (!_cts.IsCancellationRequested)
                {
                    try { var ctx = await _listener.GetContextAsync(); _ = Handle(ctx); }
                    catch (HttpListenerException) { break; }
                }
            });
        }

        private async Task Handle(HttpListenerContext ctx)
        {
            var req = ctx.Request;
            var resp = ctx.Response;
            var p = req.Url.AbsolutePath.ToLower();
            string body;
            string contentType = "application/json; charset=utf-8";
            try
            {
                switch (p)
                {
                    case "/":
                    case "/index.html":
                        body = HtmlPage;
                        contentType = "text/html; charset=utf-8";
                        break;
                    case "/api/workers":
                        body = System.Text.Json.JsonSerializer.Serialize(_host.Snapshot());
                        break;
                    case "/api/start":
                        body = _host.Start(req.QueryString["name"]) ? "started" : "notfound";
                        break;
                    case "/api/stop":
                        body = _host.Stop(req.QueryString["name"]) ? "stopped" : "notfound";
                        break;
                    case "/api/startall": _host.StartAll(); body = "all started"; break;
                    case "/api/stopall": _host.StopAll(); body = "all stopped"; break;
                    default: body = "unknown"; break;
                }
            }
            catch (Exception ex) { body = "err:" + ex.Message; }

            var bytes = Encoding.UTF8.GetBytes(body);
            resp.ContentType = contentType;
            resp.ContentLength64 = bytes.Length;
            await resp.OutputStream.WriteAsync(bytes, 0, bytes.Length);
            resp.Close();
        }

        public void Stop() { _cts.Cancel(); try { _listener.Stop(); } catch { } }

        // 纯静态报表页：数据全部由前端 fetch /api/workers 拉取，不掺 C# 插值。
        // 注意：C# 逐字字符串里双引号必须写成 ""，单引号无需转义。
        private const string HtmlPage = @"<!DOCTYPE html>
<html lang='zh-CN'>
<head>
<meta charset='utf-8'/>
<meta name='viewport' content='width=device-width, initial-scale=1'/>
<title>WCS 线程控制面板</title>
<style>
  * { box-sizing: border-box; }
  body { font-family: -apple-system, 'Segoe UI', 'Microsoft YaHei', sans-serif; margin: 0; background: #f5f7fa; color: #1f2d3d; padding: 20px; }
  h1 { font-size: 20px; margin: 0 0 4px; }
  .sub { color: #8492a6; font-size: 13px; margin-bottom: 16px; }
  .bar { display: flex; gap: 10px; margin-bottom: 14px; flex-wrap: wrap; }
  button { border: none; border-radius: 6px; padding: 8px 16px; font-size: 14px; cursor: pointer; transition: opacity .15s; }
  button:hover { opacity: .85; }
  .btn-all { background: #409eff; color: #fff; }
  .btn-refresh { background: #909399; color: #fff; }
  table { width: 100%; border-collapse: collapse; background: #fff; border-radius: 8px; overflow: hidden; box-shadow: 0 1px 4px rgba(0,0,0,.08); }
  th, td { padding: 10px 12px; text-align: left; font-size: 14px; border-bottom: 1px solid #ebeef5; }
  th { background: #fafafa; color: #606266; font-weight: 600; }
  tr:last-child td { border-bottom: none; }
  .tag { display: inline-block; padding: 2px 10px; border-radius: 10px; font-size: 12px; font-weight: 600; }
  .run { background: #f0f9eb; color: #67c23a; }
  .stop { background: #fef0f0; color: #f56c6c; }
  .op button { margin-right: 6px; padding: 5px 12px; font-size: 13px; }
  .op .on { background: #67c23a; color: #fff; }
  .op .off { background: #f56c6c; color: #fff; }
  .muted { color: #c0c4cc; }
</style>
</head>
<body>
  <h1>WCS 线程控制面板</h1>
  <div class='sub'>每条线程按名字启停 · 自动每 2 秒刷新 · 共 <span id='cnt'>0</span> 条</div>
  <div class='bar'>
    <button class='btn-all' id='btnStartAll'>全部启动</button>
    <button class='btn-all' style='background:#e6a23c' id='btnStopAll'>全部停止</button>
    <button class='btn-refresh' id='btnRefresh'>刷新</button>
  </div>
  <table>
    <thead><tr><th>线程名</th><th>状态</th><th>执行次数</th><th>最近执行</th><th>操作</th></tr></thead>
    <tbody id='rows'><tr><td colspan='5' class='muted'>加载中…</td></tr></tbody>
  </table>
<script>
function load() {
  fetch('/api/workers').then(function(r){ return r.json(); }).then(function(d){
    document.getElementById('cnt').textContent = d.length;
    var tb = document.getElementById('rows');
    tb.innerHTML = '';
    d.forEach(function(w){
      var cls = (w.state === 'RUNNING') ? 'run' : 'stop';
      var last = w.lastRunTime ? w.lastRunTime : '<span class=""muted"">—</span>';
      var tr = document.createElement('tr');
      tr.innerHTML = '<td>' + w.name + '</td>' +
        '<td><span class=""tag ' + cls + '"">' + w.state + '</span></td>' +
        '<td>' + w.runCount + '</td>' +
        '<td>' + last + '</td>' +
        '<td class=""op"">' +
          '<button class=""on"" data-op=""start"" data-name=""' + w.name + '"">启动</button>' +
          '<button class=""off"" data-op=""stop"" data-name=""' + w.name + '"">停止</button>' +
        '</td>';
      tb.appendChild(tr);
    });
  });
}
document.getElementById('rows').addEventListener('click', function(e){
  var t = e.target;
  if (t.tagName === 'BUTTON' && t.dataset.op) {
    fetch('/api/' + t.dataset.op + '?name=' + encodeURIComponent(t.dataset.name)).then(load);
  }
});
document.getElementById('btnStartAll').addEventListener('click', function(){ fetch('/api/startall').then(load); });
document.getElementById('btnStopAll').addEventListener('click', function(){ fetch('/api/stopall').then(load); });
document.getElementById('btnRefresh').addEventListener('click', load);
load();
setInterval(load, 2000);
</script>
</body>
</html>";
    }
}
