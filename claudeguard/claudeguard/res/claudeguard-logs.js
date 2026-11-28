(() => {
  "use strict";

  const statusLine = document.getElementById("cg-status");
  const refresh = document.getElementById("cg-refresh");
  const key = document.querySelector('meta[name="claudeguard-key"]').content;

  const connections = logTable("connections", ["device", "source", "domain", "route"], "暂无代理连接");
  const history = logTable("history", ["time", "device", "source", "domain"], "暂无查询记录");

  function logTable(id, columns, empty) {
    return {
      body: document.getElementById("cg-" + id),
      filter: document.getElementById("cg-" + id + "-filter"),
      columns,
      empty,
      rows: []
    };
  }

  function showRows({body, filter, columns, empty, rows}) {
    const query = filter.value.trim().toLowerCase();
    const shown = query
      ? rows.filter(row => columns.some(column => String(row[column] ?? "").toLowerCase().includes(query)))
      : rows;

    body.replaceChildren();
    for (const row of shown) {
      const entry = body.insertRow();
      for (const column of columns) entry.insertCell().textContent = row[column] || "—";
    }
    if (shown.length === 0) {
      const cell = body.insertRow().insertCell();
      cell.colSpan = columns.length;
      cell.textContent = rows.length ? "没有符合筛选条件的记录" : empty;
    }
  }

  async function load() {
    refresh.disabled = true;
    try {
      const response = await fetch("/_api/", {
        method: "POST",
        cache: "no-store",
        credentials: "same-origin",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          id: Math.floor(Math.random() * 1e8),
          method: "claudeguard_status.sh",
          params: ["status", key],
          fields: {}
        })
      });
      if (!response.ok) throw new Error("http");
      const envelope = await response.json();
      const result = String(envelope.result ?? "");
      if (!result.startsWith("b64:")) throw new Error("response");
      const decoded = Uint8Array.from(atob(result.slice(4)), c => c.charCodeAt(0));
      const data = JSON.parse(new TextDecoder().decode(decoded));
      if (!data.ok) throw new Error("status");

      statusLine.textContent = [
        data.guard ? "路由器拦截已启用" : "路由器拦截未启用",
        data.audit ? "DNS 日志记录中" : "DNS 日志未启用"
      ].join(" · ");
      const liveMessage = document.getElementById("cg-live-message");
      liveMessage.textContent = data.controller ? "" : "暂时无法读取代理连接。";
      liveMessage.hidden = data.controller;
      connections.rows = data.connections;
      connections.empty = data.controller ? "暂无代理连接" : "—";
      history.rows = data.history;
      showRows(connections);
      showRows(history);
    } catch (_) {
      statusLine.textContent = "读取失败。请确认路由器管理会话有效后刷新。";
    } finally {
      refresh.disabled = false;
    }
  }

  window.menu_hook = function () {
    window.tabtitle[window.tabtitle.length - 1] = ["", "Claude 代理保护"];
    window.tablink[window.tablink.length - 1] = ["", "Module_claudeguard.asp"];
  };
  window.addEventListener("load", () => window.show_menu(), { once: true });

  for (const table of [connections, history]) {
    table.filter.addEventListener("input", () => {
      table.body.closest(".cg-log-scroll").scrollTop = 0;
      showRows(table);
    });
  }
  refresh.addEventListener("click", load);
  load();
})();
