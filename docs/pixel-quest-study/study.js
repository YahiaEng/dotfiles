const surfaces = {
  desktop: [
    "Desktop",
    "Select a workspace, launch an app, or open a status popout directly from the desktop.",
  ],
  launcher: [
    "Launcher",
    "Open a category or type to search installed apps. Arrow keys move through results.",
  ],
  dashboard: [
    "Dashboard",
    "Switch between Activity, Media, Performance, and Weather to compare the panel interiors.",
  ],
  settings: [
    "Settings",
    "Adjust typography, connectivity, and audio from a persistent navigation column.",
  ],
  popouts: [
    "Quick Settings",
    "Wi-Fi, Ethernet, audio, and updates have separate symbols and controls. Change volume or toggle mute.",
  ],
  overview: [
    "Overview",
    "Workspaces retain familiar numbers and show what is open at a glance.",
  ],
  inbox: [
    "Inbox",
    "Group notifications by app and keep actions close to the content.",
  ],
  osd: [
    "Volume OSD",
    "The icon, bar, and numeric readout stay aligned as the volume changes.",
  ],
  lock: [
    "Lock",
    "The clock stays large and mixed-case supporting text names the session. Return to desktop ends the demo lock.",
  ],
};

const applications = [
  ["terminal", "Terminal", "Kitty"],
  ["folder", "Files", "Thunar"],
  ["globe", "Web browser", "Zen"],
  ["music", "Music", "Media player"],
  ["settings", "Settings", "System settings"],
  ["monitor", "System Monitor", "Processes and resources"],
];

const state = {
  version: "refined",
  wallpaper: "dark",
  launcherMode: "menu",
  surface: "desktop",
  section: "activity",
  settings: "appearance",
  workspace: 1,
  volume: 68,
  muted: false,
  wifi: true,
  ethernet: false,
  updates: true,
  unread: true,
  playing: false,
  app: "",
  status: "wifi",
};
const stage = document.querySelector("#stage");
const versionPicker = document.querySelector("#version-picker");
const wallpaperPicker = document.querySelector("#wallpaper-picker");
const captures = {
  desktop: "desktop",
  launcher: "launcher",
  dashboard: "dashboard",
  settings: "settings",
  popouts: "popout",
  inbox: "inbox",
};
const surfacePicker = document.querySelector("#surface-picker");

function action(label, symbol, key, className = "", body = "") {
  return `<button type="button" class="ui-button ${className}" data-action="${key}" aria-label="${label}" title="${label}">${icon(symbol)}${body}</button>`;
}

function workspaces() {
  return `<div class="workspaces" aria-label="Workspaces">${[1, 2, 3, 4, 5, 6]
    .map(
      (n) =>
        `<button type="button" class="workspace ${n === state.workspace ? "selected" : ""}" aria-pressed="${n === state.workspace}" aria-label="Workspace ${n}" data-action="workspace-${n}">${n}</button>`,
    )
    .join("")}</div>`;
}

function clock() {
  return `${icon("clock")}<time datetime="21:48">21:48</time>`;
}

function status() {
  return `<div class="hud-case status-case"><div class="status-group" aria-label="System status">
    ${action(state.wifi ? "Wi-Fi connected" : "Wi-Fi off", "wifi", "status-wifi", state.wifi ? "connected" : "inactive")}
    ${action(state.ethernet ? "Ethernet connected" : "Ethernet disconnected", "ethernet", "status-ethernet", state.ethernet ? "connected" : "inactive")}
    ${action(state.muted ? "Audio muted" : "Audio at " + state.volume + " percent", state.muted ? "muted" : "audio", "status-audio")}
    ${action(state.updates ? "2 updates available" : "System up to date", "update", "status-updates", "update-slot", state.updates ? '<span class="update-count">2</span>' : "")}
    ${action("Notification inbox", "bell", "inbox", state.unread ? "bell-slot unread" : "bell-slot")}
    <button type="button" class="clock-slot" data-action="status-clock" aria-label="Time and date, 21:48">${clock()}</button>
  </div></div>`;
}
function chrome() {
  return `<div class="quest-hud" aria-label="Pixel Quest HUD">
      <div class="hud-case resource-case"><div class="resource-slots">
        ${action("Open main menu", "compass", "launcher", "crest")}
        ${action("CPU, 28 percent", "cpu", "dash-performance", "resource", "<span><b>28%</b><small>CPU</small></span>")}
        ${action("Memory, 46 percent", "memory", "dash-performance", "resource", "<span><b>46%</b><small>RAM</small></span>")}
        ${action("Storage, 61 percent", "storage", "dash-performance", "resource", "<span><b>61%</b><small>Disk</small></span>")}
      </div></div>
      <div class="hud-case workspace-case">${workspaces()}</div>
      ${status()}
    </div>
    <div class="trail-rail" aria-label="Bottom tile rail">
      <div class="trail-side" aria-hidden="true"></div>
      <div class="trail-gate">
        ${action("Apps", "grid", "launcher-apps", "", "<span>Apps</span>")}
        ${action("Dashboard", "book", "dashboard", "", "<span>Dashboard</span>")}
      </div>
      <div class="trail-side" aria-hidden="true"></div>
    </div>`;
}
function panel(title, symbol, kicker, content, className = "") {
  return `<section class="panel ${className}" aria-label="${title}">
        <header class="panel-head"><div class="panel-glyph">${icon(symbol)}</div><div><p>${kicker}</p><h4>${title}</h4></div>
        ${action("Close " + title, "close", "desktop", "panel-close")}</header>
        ${content}
    </section>`;
}

function appRows(items) {
  return items.length
    ? items
        .map(
          ([symbol, label, detail]) =>
            `<button type="button" class="app-row" data-action="app-${label}"><span class="app-icon ${symbol}">${icon(symbol)}</span><span><strong>${label}</strong><small>${detail}</small></span>${icon("chevron")}</button>`,
        )
        .join("")
    : '<p class="empty">No matching applications.</p>';
}

function launcher() {
  const categories = [
    ["grid", "Apps", "Find an installed application", "launcher-apps"],
    [
      "monitor",
      "Capture",
      "Take a screenshot or record your screen",
      "capture",
    ],
    ["book", "Tools", "Open the dashboard and system readouts", "dashboard"],
    ["settings", "Style", "Adjust the theme and type", "settings"],
    ["wifi", "Setup", "Network and system controls", "popouts"],
    ["lock", "System", "Open the session lock screen", "lock"],
  ];
  const content =
    state.launcherMode === "apps"
      ? `<h5>Installed apps</h5><div class="app-list" id="app-results">${appRows(applications)}</div>
    ${action("Back to main menu", "compass", "launcher", "launcher-back", "<span>Main menu</span>")}`
      : `<div class="app-list" id="app-results">${categories.map(([glyph, name, detail, key]) => `<button type="button" class="app-row" data-action="${key}"><span class="app-icon">${icon(glyph)}</span><span><strong>${name}</strong><small>${detail}</small></span>${icon("chevron")}</button>`).join("")}</div>`;
  return panel(
    state.launcherMode === "apps" ? "Applications" : "Main menu",
    "compass",
    "Pixel Quest",
    `<div class="launcher-content"><label class="search-field">${icon("search")}<input type="search" id="app-search" autocomplete="off" placeholder="Search applications" aria-label="Search applications"><kbd>Esc</kbd></label>${content}<div class="dialogue-keys"><span><kbd>↑ ↓</kbd> Select</span><span><kbd>Enter</kbd> Open</span></div></div>`,
    "launcher-panel",
  );
}
function switcher(options, selected, prefix) {
  return `<div class="inner-tabs" role="group" aria-label="${prefix === "dash" ? "Dashboard section" : "Settings page"}">
        ${options
          .map(
            ([key, name, symbol]) =>
              `<button type="button" data-action="${prefix}-${key}" aria-pressed="${key === selected}">${icon(symbol)}<span>${name}</span></button>`,
          )
          .join("")}
    </div>`;
}

const metric = (title, number, detail, pct) =>
  `<article class="metric"><span>${title}</span><strong>${number}</strong><small>${detail}</small><div class="meter"><i style="width:${pct}%"></i></div></article>`;

function dashboard() {
  const tabs = [
    ["activity", "Activity", "book"],
    ["media", "Media", "music"],
    ["performance", "Performance", "cpu"],
    ["weather", "Weather", "sun"],
  ];
  let body;
  switch (state.section) {
    case "media":
      body = `<div class="player-layout"><div class="album" aria-label="Detail from the Arborealis wallpaper"></div><div>
                <span class="demo-label">Local player</span><h5>Along the river</h5><p>Exploration soundtrack</p>
                <div class="meter"><i style="width:39%"></i></div><div class="track-time"><span>1:24</span><span>3:36</span></div>
                <div class="transport">${action(state.playing ? "Pause track" : "Play track", state.playing ? "pause" : "play", "play-track", "accent-button")}
                ${action("Open volume controls", "audio", "status-audio")}</div></div></div>`;
      break;
    case "performance":
      body = `<div class="metrics-grid">${metric("CPU", "28%", "8 cores", 28)}${metric("Memory", "46%", "14.7 of 32 GB", 46)}
                ${metric("Storage", "61%", "388 GB free", 61)}${metric("Network", "82%", "Signal strength", 82)}</div>`;
      break;
    case "weather":
      body = `<div class="weather-card">${icon("sun")}<div><span>Camp forecast</span><strong>18°</strong><small>Clear skies · Low 11°</small></div></div>
                <div class="weather-tiles">${["22:00", "23:00", "00:00", "01:00"].map((hour, i) => `<div><span>${hour}</span><b>${18 - i}°</b></div>`).join("")}</div>`;
      break;
    default:
      body = `<div class="activity-grid">
        <div class="journal-card"><p class="demo-label">Sunday, December 6</p><strong class="journal-clock">21:48</strong>
          <div class="month-title"><b>December 2026</b>${action("Open calendar", "clock", "status-clock")}</div>
          <div class="calendar month-grid">${["M", "T", "W", "T", "F", "S", "S"].map((d) => `<b>${d}</b>`).join("")}<i></i>
            ${Array.from({ length: 31 }, (_, i) => `<span class="${i === 5 ? "today" : ""}">${i + 1}</span>`).join("")}
          </div>
        </div>
        <div class="activity-rows">
          <button data-action="dash-weather">${icon("sun")}<span><b>18° · Clear</b><small>Camp forecast</small></span>${icon("chevron")}</button>
          <button data-action="dash-media">${icon("music")}<span><b>Along the River</b><small>${state.playing ? "Playing" : "Paused"} · Local player</small></span>${icon("chevron")}</button>
          <button data-action="dash-performance">${icon("cpu")}<span><b>System resources</b><small>28% CPU · 46% RAM · 61% disk</small></span>${icon("chevron")}</button>
          <div class="journal-actions">${action("Quick Settings", "settings", "popouts", "", "<span>Controls</span>")}
            ${action("Inbox", "inbox", "inbox", "", "<span>Inbox</span>")}</div>
        </div></div>`;
  }
  return panel(
    "Dashboard",
    "book",
    "Pixel Quest",
    `${switcher(tabs, state.section, "dash")}<div class="dashboard-body">${body}</div>`,
    "dashboard-panel",
  );
}

function toggleRow(key, title, description, checked) {
  return `<button type="button" class="setting-row" role="switch" aria-label="${title}" aria-checked="${checked}" data-action="toggle-${key}">
        <span><b>${title}</b><small>${description}</small></span><span class="switch-track" aria-hidden="true"></span></button>`;
}

function volumeControl() {
  return `<label class="volume-control"><span>${state.muted ? "Muted" : "Output volume"} <output id="level">${state.volume}%</output></span>
        <input id="volume" type="range" min="0" max="100" value="${state.volume}" aria-label="Output volume"></label>`;
}

function settings() {
  const pages = [
    ["appearance", "Appearance", "settings"],
    ["network", "Network", "wifi"],
    ["audio", "Sound", "audio"],
  ];
  const content = {
    appearance: `<h5>Appearance</h5><div class="setting-row"><span><b>Desktop theme</b><small>Pixel Quest</small></span><span class="palette"><i></i><i></i><i></i></span></div>
            <div class="setting-row"><span><b>Interface font</b><small>Pixeloid Sans · 18 px body</small></span><strong class="font-sample">Aa</strong></div>
            <div class="setting-row"><span><b>Terminal font</b><small>IBM Plex Mono · 14 px</small></span><strong class="mono font-sample">Aa</strong></div>`,
    network: `<h5>Network</h5>${toggleRow("wifi", "Wi-Fi", state.wifi ? "Camp Wi-Fi · Connected" : "Wireless off", state.wifi)}
            ${toggleRow("ethernet", "Ethernet", state.ethernet ? "Connected" : "Cable unplugged", state.ethernet)}`,
    audio: `<h5>Sound</h5><div class="setting-row"><span><b>Output</b><small>Speakers · Line out</small></span>${icon("audio")}</div>
            ${volumeControl()}${toggleRow("muted", "Mute sound", "Mute output on this device", state.muted)}`,
  };
  return panel(
    "System Settings",
    "settings",
    "Desktop preferences",
    `<div class="settings-layout">
        ${switcher(pages, state.settings, "settings-tab")}<div class="settings-content">${content[state.settings]}</div></div>`,
    "settings-panel",
  );
}

function popouts() {
  if (state.status === "clock") {
    return panel(
      "Sunday, December 6",
      "clock",
      "Time and date",
      `<div class="quick-body"><div class="calendar">${["M", "T", "W", "T", "F", "S", "S"].map((d) => `<b>${d}</b>`).join("")}
            ${Array.from({ length: 31 }, (_, i) => `<span class="${i === 5 ? "today" : ""}">${i + 1}</span>`).join("")}</div></div>`,
      "status-panel",
    );
  }
  if (state.status === "updates") {
    return panel(
      "System updates",
      "update",
      "System status",
      `<div class="quick-body"><p>${state.updates ? "Two packages are ready to update." : "Your packages are up to date."}</p>
            ${state.updates ? action("Mark as reviewed", "check", "review-updates", "accent-button", "<span>Mark reviewed</span>") : ""}</div>`,
      "status-panel",
    );
  }
  return panel(
    "Quick Settings",
    state.status === "audio" ? "audio" : "settings",
    "System controls",
    `<div class="quick-body">
        <div class="quick-tiles">${action("Toggle Wi-Fi", "wifi", "toggle-wifi", state.wifi ? "tile on" : "tile", `<span><b>Wi-Fi</b><small>${state.wifi ? "Camp Wi-Fi" : "Off"}</small></span>`)}
        ${action("Toggle Ethernet", "ethernet", "toggle-ethernet", state.ethernet ? "tile on" : "tile", `<span><b>Ethernet</b><small>${state.ethernet ? "Connected" : "Unplugged"}</small></span>`)}</div>
        ${volumeControl()}${action(state.muted ? "Unmute" : "Mute", state.muted ? "muted" : "audio", "toggle-muted", "mute-action", `<span>${state.muted ? "Unmute" : "Mute"}</span>`)}
    </div>`,
    "status-panel",
  );
}

function overview() {
  return panel(
    "Workspaces",
    "windows",
    "Overview",
    `<div class="overview-grid">${[
      "Studio",
      "Research",
      "Files",
      "Listening",
      "Spare",
      "Spare",
    ]
      .map(
        (name, i) =>
          `<button type="button" data-action="workspace-${i + 1}" aria-pressed="${state.workspace === i + 1}"><span class="mini-window">${i < 4 ? icon(["terminal", "globe", "folder", "music"][i]) : ""}</span>
        <span><b>${i + 1}</b> ${name}</span></button>`,
      )
      .join("")}</div>`,
    "overview-panel",
  );
}

function inbox() {
  return panel(
    "Inbox",
    "inbox",
    "Notifications",
    `<div class="quick-body inbox-body">${
      state.unread
        ? `<article>${icon("update")}<div><h5>System</h5><p>Package updates are available.</p>${action("View updates", "chevron", "status-updates", "", "<span>View updates</span>")}</div></article>
         <article>${icon("folder")}<div><h5>Files</h5><p>Screenshot saved to Pictures.</p></div></article>
         ${action("Clear notifications", "check", "clear-inbox", "", "<span>Clear notifications</span>")}`
        : '<p class="empty">You’re all caught up.</p>'
    }</div>`,
    "status-panel",
  );
}

function appWindow() {
  const detail = applications.find((app) => app[1] === state.app);
  return panel(
    detail[1],
    detail[0],
    detail[2],
    `<div class="app-demo-body"><p>This application represents a running window in the theme.</p>
        ${action("Go back to Applications", "grid", "launcher", "", "<span>Back to Applications</span>")}</div>`,
    "launcher-panel",
  );
}

function surfaceMarkup() {
  switch (state.surface) {
    case "launcher":
      return launcher();
    case "dashboard":
      return dashboard();
    case "settings":
      return settings();
    case "popouts":
      return popouts();
    case "overview":
      return overview();
    case "inbox":
      return inbox();
    case "app":
      return appWindow();
    case "capture":
      return panel(
        "Screen capture",
        "monitor",
        "Capture",
        `<div class="quick-body">
        <p>Choose a capture mode.</p>
        <div class="capture-options">${action("Full screen", "monitor", "capture-done", "", "<span>Full screen</span>")}
        ${action("Select region", "windows", "capture-done", "", "<span>Select region</span>")}</div>
        ${state.captureDone ? '<p role="status">Capture target selected in the prototype.</p>' : ""}
      </div>`,
        "launcher-panel",
      );
    case "osd":
      return `<div class="osd" aria-label="Volume on-screen display"><div>${icon(state.muted ? "muted" : "audio")}</div>${volumeControl()}</div>`;
    case "lock":
      return `<div class="lock-preview" aria-label="Lock screen preview">
            <span class="lock-medallion">${icon("lock")}</span><time datetime="21:48">21:48</time><span>Sunday, December 6</span>
            ${action("Return to desktop", "monitor", "desktop", "accent-button", "<span>Return to desktop</span>")}</div>`;
    default:
      return "";
  }
}

function render() {
  const surface = surfaces[state.surface] || [
    state.surface === "capture" ? "Capture" : state.app,
    "A desktop surface in the interactive prototype.",
  ];
  const capture = state.version === "current" ? captures[state.surface] : null;
  stage.className = `stage ${state.wallpaper === "light" ? "daylight" : ""} ${state.surface === "lock" ? "locked" : ""} ${capture ? "current" : ""}`;
  stage.setAttribute(
    "aria-label",
    capture
      ? "Current Pixel Quest capture"
      : "Refined Pixel Quest desktop preview",
  );
  stage.innerHTML = capture
    ? `<img class="baseline" src="assets/current-${capture}.png" alt="Current Pixel Quest ${surface[0]} in isolated Mango">`
    : `${state.surface === "lock" ? "" : chrome()}${surfaceMarkup()}`;
  document.querySelector("#prototype-title").textContent =
    state.surface === "desktop" ? "HUD & edge rail" : surface[0];
  document.querySelector("#surface-title").textContent = capture
    ? "Current Pixel Quest · actual capture"
    : surface[0];
  document.querySelector("#surface-note").textContent = capture
    ? "Quickshell in an isolated Mango session with Arborealis Dusk."
    : surface[1];
  versionPicker.querySelectorAll("button").forEach((button) => {
    const current = button.dataset.version === "current";
    button.disabled = current && !captures[state.surface];
    button.setAttribute(
      "aria-pressed",
      String(button.dataset.version === state.version),
    );
  });
  wallpaperPicker.querySelectorAll("button").forEach((button) => {
    button.disabled = !!capture;
    button.setAttribute(
      "aria-pressed",
      String(button.dataset.wallpaper === (capture ? "dark" : state.wallpaper)),
    );
  });
  surfacePicker
    .querySelectorAll("button")
    .forEach((button) =>
      button.setAttribute(
        "aria-pressed",
        String(button.dataset.surface === state.surface),
      ),
    );
}
function setSurface(name) {
  state.surface = name;
  if (!captures[name]) state.version = "refined";
  render();
}

function showSurface(name) {
  if (name === "popouts") state.status = "wifi";
  if (name === "launcher") state.launcherMode = "menu";
  setSurface(name);
}

function handleAction(key) {
  if (key === "launcher" || key === "launcher-apps") {
    state.launcherMode = key === "launcher" ? "menu" : "apps";
    setSurface("launcher");
  } else if (key === "capture-done") {
    state.captureDone = true;
    render();
  } else if (key.startsWith("workspace-")) {
    state.workspace = Number(key.slice(10));
    setSurface("desktop");
  } else if (key.startsWith("status-")) {
    state.status = key.slice(7);
    setSurface("popouts");
  } else if (key.startsWith("dash-")) {
    state.section = key.slice(5);
    setSurface("dashboard");
  } else if (key.startsWith("settings-tab-")) {
    state.settings = key.slice(13);
    setSurface("settings");
  } else if (key.startsWith("toggle-")) {
    const property = key.slice(7);
    state[property] = !state[property];
    render();
  } else if (key.startsWith("app-")) {
    state.app = key.slice(4);
    setSurface(state.app === "Settings" ? "settings" : "app");
  } else if (
    key === "review-updates" ||
    key === "clear-inbox" ||
    key === "play-track"
  ) {
    if (key === "review-updates") state.updates = false;
    if (key === "clear-inbox") state.unread = false;
    if (key === "play-track") state.playing = !state.playing;
    render();
  } else {
    setSurface(key);
  }
}

surfacePicker.innerHTML = Object.entries(surfaces)
  .map(
    ([key, [name]]) =>
      `<button type="button" data-surface="${key}" aria-pressed="false">${name}</button>`,
  )
  .join("");
document.querySelector("#icon-grid").innerHTML = [
  ["wifi", "Wi-Fi"],
  ["ethernet", "Ethernet"],
  ["audio", "Audio"],
  ["muted", "Mute"],
  ["update", "Updates"],
  ["clock", "Clock"],
  ["bell", "Inbox"],
  ["battery", "Battery"],
]
  .map(([key, name]) => `<div><span>${icon(key)}</span><b>${name}</b></div>`)
  .join("");
document.querySelector("#clock-chip").innerHTML = clock();

versionPicker.addEventListener("click", (event) => {
  const button = event.target.closest("[data-version]");
  if (!button || button.disabled) return;
  state.version = button.dataset.version;
  render();
});
wallpaperPicker.addEventListener("click", (event) => {
  const button = event.target.closest("[data-wallpaper]");
  if (!button || button.disabled) return;
  state.wallpaper = button.dataset.wallpaper;
  render();
});
surfacePicker.addEventListener("click", (event) => {
  const button = event.target.closest("[data-surface]");
  if (button) showSurface(button.dataset.surface);
});
stage.addEventListener("click", (event) => {
  const button = event.target.closest("[data-action]");
  if (!button) return;
  const key = button.dataset.action;
  handleAction(key);
  if (state.surface === "launcher" && state.launcherMode === "apps")
    stage.querySelector("input")?.focus({ preventScroll: true });
  else
    (
      Array.from(stage.querySelectorAll("[data-action]")).find(
        (el) => el.dataset.action === key,
      ) || stage
    ).focus({ preventScroll: true });
});
stage.addEventListener("input", (event) => {
  if (event.target.id === "volume") {
    state.volume = Number(event.target.value);
    stage.querySelector("#level").textContent = state.volume + "%";
  } else if (event.target.id === "app-search") {
    const term = event.target.value.trim().toLowerCase();
    stage.querySelector("#app-results").innerHTML = appRows(
      applications.filter(([, label, detail]) =>
        (label + " " + detail).toLowerCase().includes(term),
      ),
    );
  }
});
stage.addEventListener("keydown", (event) => {
  if (state.surface !== "launcher") return;
  const rows = Array.from(stage.querySelectorAll(".app-row"));
  if (event.key === "Enter" && event.target.id === "app-search")
    rows[0]?.click();
  if (event.key !== "ArrowDown" && event.key !== "ArrowUp") return;
  event.preventDefault();
  const current = rows.indexOf(document.activeElement);
  const next = Math.max(
    -1,
    Math.min(rows.length - 1, current + (event.key === "ArrowDown" ? 1 : -1)),
  );
  if (next === -1) stage.querySelector("#app-search").focus();
  else rows[next]?.focus();
});
const expand = document.querySelector("#wide-view");
expand.addEventListener("click", () => {
  const enlarged = document
    .querySelector(".prototype")
    .classList.toggle("expanded");
  expand.setAttribute("aria-pressed", String(enlarged));
  expand.textContent = enlarged ? "Restore view" : "Expand view";
  if (enlarged) expand.focus();
});
document.addEventListener("keydown", (event) => {
  if (event.key !== "Escape") return;
  if (document.querySelector(".prototype").classList.contains("expanded"))
    expand.click();
  else if (state.surface !== "desktop") setSurface("desktop");
});

render();
