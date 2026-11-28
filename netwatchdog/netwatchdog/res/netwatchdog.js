(function () {
  'use strict';
  var loaded = false, busy = false, logs = {events: '', evidence: ''}, logTab = 'events';
  function el(id) { return document.getElementById(id); }
  function text(id, value) { el(id).textContent = value; }
  function message(value, error) { var box = el('nw-message'); box.textContent = value; box.className = error ? 'nw-error' : ''; box.style.display = 'block'; }
  function request(action, fields, done) {
    $.ajax({type: 'POST', url: '/_api/', cache: false, timeout: 30000, dataType: 'json',
      data: JSON.stringify({id: Math.floor(Math.random() * 100000000), method: 'netwatchdog_api.sh', params: [action], fields: fields || {}}),
      success: function (response) {
        try { var payload = response.result; if (typeof payload === 'string' && payload.indexOf('b64:') === 0) { payload = new TextDecoder('utf-8').decode(Uint8Array.from(atob(payload.slice(4)), function (c) { return c.charCodeAt(0); })); } var result = typeof payload === 'string' ? JSON.parse(payload) : payload; if (!result || !result.ok) { throw new Error(result && result.message || '插件未返回有效结果'); } done(null, result); }
        catch (error) { done(error); }
      },
      error: function () { done(new Error('无法读取路由器，请确认管理会话仍有效，或稍后刷新页面。')); }
    });
  }
  function readStatus(source) { var result = {}; source.split('\n').forEach(function (line) { var split = line.indexOf('='); if (split > 0) { result[line.slice(0, split)] = line.slice(split + 1); } }); return result; }
  function duration(seconds) { seconds = Math.max(0, Math.ceil(seconds)); return seconds >= 3600 ? Math.floor(seconds / 3600) + ' 小时 ' + Math.ceil((seconds % 3600) / 60) + ' 分' : Math.ceil(seconds / 60) + ' 分钟'; }
  function renderLog() { text('nw-log', logs[logTab] || (logTab === 'events' ? '暂无事件。' : '尚未发生自动重启，没有故障现场记录。')); }
  function render(data) {
    var status = readStatus(data.status), epoch = Number(status.checked_epoch || 0), age = Number(data.now) - epoch;
    var health = '等待检查', detail = '等待下一次定时检测', color = 'nw-muted';
    if (data.enabled === '0') { health = '监控已关闭'; detail = '不会自动重启'; }
    else if (data.scheduled !== '1') { health = '任务未启动'; detail = '请保存设置以恢复监控'; color = 'nw-warn'; }
    else if (epoch && age >= 0 && age <= 180) {
      if (status.health === 'HEALTHY') { health = '网络正常'; detail = '外网与 DNS 均正常'; color = 'nw-ok'; }
      else if (status.health === 'FAILED') { health = '发现异常'; detail = status.reason === 'local_dns_unresponsive' ? '本地 DNS 无响应' : '外网探测未通过'; color = 'nw-warn'; }
      else { health = '状态待确认'; detail = '请查看日志'; }
    } else if (epoch) { health = '状态待更新'; detail = '最近检查超过 3 分钟'; color = 'nw-warn'; }
    text('nw-health', health); el('nw-health').className = color; text('nw-health-note', detail);
    text('nw-last-check', status.checked_at ? status.checked_at.replace(' ', '\n') : '尚未检查');
    text('nw-failures', (status.failure_samples || '0') + ' 次');
    text('nw-failure-note', '已持续 ' + Math.floor(Number(status.failure_seconds || 0) / 60) + ' 分钟 / 阈值 ' + Number(data.delay) / 60 + ' 分钟');
    var remaining = Number(data.last_reboot || 0) + Number(data.cooldown) - Number(data.now);
    var protections = {BOOT_GRACE:'开机保护中',CLOCK_UNSYNC:'等待时间同步',HISTORY_INVALID:'重启记录异常',CLOCK_ROLLBACK:'系统时间回退',MONITOR_ONLY:'仅记录模式'};
    text('nw-cooldown', data.enabled === '0' ? '监控已关闭' : data.auto === '0' ? '仅记录模式' : protections[status.action] || (remaining > 0 ? '冷却 ' + duration(remaining) : '保护已就绪'));
    text('nw-reboot-note', data.last_reboot ? '上次：' + new Date(Number(data.last_reboot) * 1000).toLocaleString('zh-CN', {hour12:false}) : '尚未自动重启');
    if (!loaded) { el('nw-enabled').value = data.enabled; el('nw-auto').value = data.auto; el('nw-delay').value = data.delay; el('nw-grace').value = data.grace; el('nw-interval').value = data.cooldown; loaded = true; }
    logs.events = data.events; logs.evidence = data.evidence; renderLog();
  }
  function refresh(manual) { if (busy) { return; } busy = true; request('status', {}, function (error, data) { busy = false; if (error) { message(error.message, true); } else { render(data); if (manual) { message('状态已刷新。', false); } } }); }
  function controls(disabled) { ['nw-save','nw-probe','nw-refresh'].forEach(function (id) { el(id).disabled = disabled; }); }
  function save() {
    if (busy || !loaded) { return; } busy = true; controls(true);
    request('save', {netwatchdog_enable:el('nw-enabled').value,netwatchdog_auto:el('nw-auto').value,netwatchdog_delay:el('nw-delay').value,netwatchdog_grace:el('nw-grace').value,netwatchdog_cooldown:el('nw-interval').value}, function (error, data) {
      busy = false; controls(false); if (error) { message(error.message, true); return; } loaded = false; message(data.message, false); refresh(false);
    });
  }
  function probe() {
    if (busy) { return; } busy = true; controls(true); message('正在检测外网与 DNS，不会触发重启…', false);
    request('probe', {}, function (error, data) { busy = false; controls(false); if (error) { message(error.message, true); return; }
      var output = data.output || '', good = output.indexOf('health=HEALTHY') >= 0;
      var detail = output.indexOf('reason=local_dns_unresponsive') >= 0 ? '本地 DNS 无响应' : '外网探测未通过';
      message(good ? '即时检测通过：外网与 DNS 正常。本次检测不累计故障次数。' : '即时检测发现异常：' + detail + '。本次检测不会触发重启。', !good);
    });
  }
  window.nwInit = function () {
    window.menu_hook = function () { tabtitle[tabtitle.length - 1] = ['', '网络守护']; tablink[tablink.length - 1] = ['', 'Module_netwatchdog.asp']; };
    show_menu();
    el('nw-save').onclick = save; el('nw-probe').onclick = probe; el('nw-refresh').onclick = function () { refresh(true); };
    ['events','evidence'].forEach(function (tab) { el('nw-' + tab + '-tab').onclick = function () { logTab = tab; ['events','evidence'].forEach(function (name) { el('nw-' + name + '-tab').setAttribute('aria-selected', String(name === tab)); }); renderLog(); }; });
    el('nw-export').onclick = function () { var blob = new Blob(['网络守护运行日志\n\n' + logs.events + '\n\n上次自动重启前现场\n' + logs.evidence], {type:'text/plain;charset=utf-8'}); var url = URL.createObjectURL(blob), link = document.createElement('a'); link.href = url; link.download = 'netwatchdog-logs.txt'; document.body.appendChild(link); link.click(); document.body.removeChild(link); setTimeout(function () { URL.revokeObjectURL(url); }, 1000); };
    refresh(false); setInterval(function () { if (!document.hidden) { refresh(false); } }, 10000);
  };
}());
