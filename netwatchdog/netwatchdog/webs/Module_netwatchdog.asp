<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta http-equiv="X-UA-Compatible" content="IE=edge">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="Cache-Control" content="no-store">
<title>软件中心 - 网络守护</title>
<link rel="stylesheet" href="/index_style.css">
<link rel="stylesheet" href="/form_style.css">
<link rel="stylesheet" href="/css/element.css">
<link rel="stylesheet" href="/res/softcenter.css">
<link rel="stylesheet" href="/res/netwatchdog.css">
<script src="/js/jquery.js"></script>
<script src="/state.js"></script>
<script src="/general.js"></script>
<script src="/popup.js"></script>
<script src="/help.js"></script>
<script src="/res/softcenter.js"></script>
<script src="/res/netwatchdog.js"></script>
</head>
<body onload="nwInit();">
<div id="TopBanner"></div><div id="Loading" class="popup_bg"></div>
<form name="form" onsubmit="return false;">
<input type="hidden" name="current_page" value="Module_netwatchdog.asp">
<input type="hidden" name="next_page" value="Module_netwatchdog.asp">
<input type="hidden" name="modified" value="0">
<input type="hidden" name="action_mode" value="">
<input type="hidden" name="action_script" value="">
<input type="hidden" name="action_wait" value="">
<input type="hidden" name="preferred_lang" value="<% nvram_get("preferred_lang"); %>">
<input type="hidden" name="firmver" value="<% nvram_get("firmver"); %>">
<table class="content" align="center" cellpadding="0" cellspacing="0"><tr>
<td width="17"></td><td valign="top" width="202"><div id="mainMenu"></div><div id="subMenu"></div></td>
<td valign="top"><div id="tabMenu" class="submenuBlock"></div>
<main id="nw-panel">
  <header class="nw-heading">
    <img src="/res/icon-netwatchdog.png" alt="" width="48" height="48">
    <div><h1>网络守护 <span class="nw-version">1.0.0</span></h1><p>监测外网与 DNS，持续故障时自动恢复。</p></div>
    <a class="nw-back" href="/Module_Softcenter.asp">返回软件中心</a>
  </header>
  <section class="nw-overview" aria-label="监控状态">
    <div class="nw-card"><span class="nw-label">当前状态</span><strong id="nw-health">读取中…</strong><span id="nw-health-note">正在连接监控服务</span></div>
    <div class="nw-card"><span class="nw-label">最近检查</span><strong id="nw-last-check">—</strong><span>每分钟自动检测</span></div>
    <div class="nw-card"><span class="nw-label">连续异常</span><strong id="nw-failures">—</strong><span id="nw-failure-note">恢复后自动清零</span></div>
    <div class="nw-card"><span class="nw-label">重启保护</span><strong id="nw-cooldown">—</strong><span id="nw-reboot-note">尚未自动重启</span></div>
  </section>
  <div id="nw-message" role="status" aria-live="polite"></div>
  <section class="nw-section"><h2>监控设置</h2>
    <div class="nw-fields">
      <label for="nw-enabled">启用监控</label><select id="nw-enabled"><option value="1">已开启</option><option value="0">已关闭</option></select>
      <label for="nw-auto">故障处理</label><select id="nw-auto"><option value="1">自动重启路由器</option><option value="0">仅记录，不自动重启</option></select>
      <label for="nw-delay">连续故障阈值</label><select id="nw-delay"><option value="300">5 分钟（推荐）</option><option value="600">10 分钟</option><option value="900">15 分钟</option><option value="1800">30 分钟</option></select>
      <label for="nw-grace">开机保护时间</label><select id="nw-grace"><option value="600">10 分钟（推荐）</option><option value="900">15 分钟</option><option value="1800">30 分钟</option></select>
      <label for="nw-interval">两次重启至少间隔</label><select id="nw-interval"><option value="21600">6 小时（推荐）</option><option value="43200">12 小时</option><option value="86400">24 小时</option></select>
    </div>
    <p class="nw-help">短暂掉线不会立即触发重启。只有连续异常达到阈值，且通过开机保护与冷却检查后，才执行自动恢复。重启会短暂中断家庭网络。</p>
    <div class="nw-actions"><button type="button" id="nw-save" class="nw-primary">保存设置</button><button type="button" id="nw-probe">立即检测（不重启）</button><button type="button" id="nw-refresh">刷新状态</button></div>
  </section>
  <section class="nw-section"><div class="nw-log-heading"><h2>运行日志</h2><button type="button" id="nw-export">导出日志</button></div>
    <div class="nw-tabs" role="tablist" aria-label="日志类型"><button type="button" id="nw-events-tab" role="tab" aria-selected="true" aria-controls="nw-log">最近事件</button><button type="button" id="nw-evidence-tab" role="tab" aria-selected="false" aria-controls="nw-log">上次重启前的现场</button></div>
    <pre id="nw-log" role="tabpanel" tabindex="0">正在读取日志…</pre>
    <p class="nw-help">重启前自动保存现场；事件日志轮换保存。自动重启记录与冷却时间在重启后保留。</p>
  </section>
  <footer class="nw-footer">适配当前 RT-AX86U · 本地运行 · 状态每 10 秒刷新</footer>
</main></td><td width="10"></td></tr></table>
</form><div id="footer"></div>
</body></html>
