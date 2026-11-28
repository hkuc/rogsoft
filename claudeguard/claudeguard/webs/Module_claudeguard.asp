<!doctype html>
<html lang="zh-CN">
<head>
  <meta charset="utf-8">
  <meta http-equiv="Cache-Control" content="no-store">
  <meta name="claudeguard-key" content="__CLAUDEGUARD_UI_KEY__">
  <title>软件中心 - Claude 代理保护</title>
  <link rel="stylesheet" href="/index_style.css">
  <link rel="stylesheet" href="/form_style.css">
  <link rel="stylesheet" href="/css/element.css">
  <link rel="stylesheet" href="/res/softcenter.css">
  <link rel="stylesheet" href="/res/claudeguard-logs.css">
  <script src="/js/jquery.js"></script>
  <script src="/state.js"></script>
  <script src="/general.js"></script>
  <script src="/popup.js"></script>
  <script src="/help.js"></script>
  <script src="/res/softcenter.js"></script>
  <script src="/res/claudeguard-logs.js" defer></script>
</head>
<body>
  <div id="TopBanner"></div>
  <div id="Loading" class="popup_bg"></div>
  <table class="content" role="presentation" align="center" cellpadding="0" cellspacing="0">
    <tr>
      <td width="17"></td>
      <td width="202" valign="top">
        <div id="mainMenu"></div>
        <div id="subMenu"></div>
      </td>
      <td valign="top">
        <div id="tabMenu" class="submenuBlock"></div>
        <main id="FormTitle" class="FormTitle cg-panel">
          <header class="cg-heading">
            <h1 class="formfonttitle">Claude 代理保护</h1>
            <a href="/Module_Softcenter.asp" title="返回软件中心">
              <img src="/images/backprev.png" alt="返回软件中心" width="40" height="40">
            </a>
          </header>
          <div class="splitLine"></div>

          <table class="FormTable cg-status" aria-labelledby="cg-status-heading">
            <thead><tr><td colspan="2" id="cg-status-heading">状态</td></tr></thead>
            <tbody>
              <tr>
                <th scope="row">运行状态</th>
                <td>
                  <div class="cg-status-controls">
                    <p id="cg-status" role="status">正在读取路由器状态…</p>
                    <button id="cg-refresh" class="button_gen" type="button">刷新</button>
                  </div>
                </td>
              </tr>
            </tbody>
          </table>

          <div class="cg-log-filter">
            <label for="cg-connections-filter">筛选代理连接</label>
            <input id="cg-connections-filter" class="input_25_table" type="search" placeholder="设备名、来源 IP 或域名" aria-controls="cg-connections" autocomplete="off" spellcheck="false">
          </div>
          <div class="cg-log-scroll" role="region" aria-labelledby="cg-live-heading" tabindex="0">
            <table class="FormTable cg-log" aria-labelledby="cg-live-heading">
              <thead>
                <tr><td colspan="4" id="cg-live-heading">当前代理连接</td></tr>
                <tr>
                  <th scope="col">设备</th>
                  <th scope="col">来源 IP</th>
                  <th scope="col">目标域名</th>
                  <th scope="col">代理路径</th>
                </tr>
              </thead>
              <tbody id="cg-connections"></tbody>
            </table>
          </div>
          <p id="cg-live-message" class="cg-note" hidden></p>

          <div class="cg-log-filter">
            <label for="cg-history-filter">筛选 DNS 查询</label>
            <input id="cg-history-filter" class="input_25_table" type="search" placeholder="设备名、来源 IP 或域名" aria-controls="cg-history" autocomplete="off" spellcheck="false">
          </div>
          <div class="cg-log-scroll" role="region" aria-labelledby="cg-history-heading" tabindex="0">
            <table class="FormTable cg-log cg-history" aria-labelledby="cg-history-heading">
              <thead>
                <tr><td colspan="4" id="cg-history-heading">最近 DNS 查询</td></tr>
                <tr>
                  <th scope="col">时间</th>
                  <th scope="col">设备</th>
                  <th scope="col">来源 IP</th>
                  <th scope="col">匹配域名</th>
                </tr>
              </thead>
              <tbody id="cg-history"></tbody>
            </table>
          </div>
          <p class="cg-note">最多显示 100 条域名查询记录。</p>
        </main>
      </td>
      <td width="10"></td>
    </tr>
  </table>
  <div id="footer"></div>
</body>
</html>
