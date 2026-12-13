import { drawIcons, icon } from "./icons.js?v=4";
import { paperSound } from "./paper-sound.js?v=4";

const apps = {
  files: { name: "Files", category: "File manager", command: "FILES", detail: "Home · Projects · Downloads" },
  edit: { name: "Editor", category: "Text editor", command: "EDITOR", detail: "Atlas shell · Review checklist" },
  term: { name: "Terminal", category: "System utility", command: "TERM", detail: "$ atlas session status" },
  web: { name: "Browser", category: "Web browser", command: "BROWSER", detail: "Atlas documentation" },
  music: { name: "Music", category: "Audio player", command: "MUSIC", detail: "Side A · Blue hour" },
  video: { name: "Video", category: "Video player", command: "VIDEO", detail: "Field recording · 04:28" },
  photo: { name: "Photos", category: "Image viewer", command: "PHOTOS", detail: "Contact sheet · 12 images" },
};

const workspaces = {
  work: { name: "Work", number: "1", tools: ["files", "edit", "term"], running: ["edit", "term"] },
  media: { name: "Media", number: "2", tools: ["music", "video", "photo"], running: ["music", "photo"] },
};
const workspaceKeys = Object.keys(workspaces);
const surfaceNames = {
  desktop: "Desktop", menu: "Super menu", apps: "Apps", overview: "Overview",
  dashboard: "Dashboard", settings: "Settings", status: "Status",
  cabinet: "Program cabinet", note: "Note editor", app: "App window",
};
const surfaceKeys = ["desktop", "menu", "apps", "overview", "dashboard", "settings", "status"];
const statusNames = { net: "Network", audio: "Audio", clock: "Clock" };
const wallpapers = {
  etching: { name: "Shoreline etching" },
  hills: { name: "Pastel Hills", author: "Lionel", resolution: "3200 × 2000", license: "LGPL-3.0", source: "https://github.com/KDE/plasma-workspace-wallpapers/tree/master/PastelHills" },
  nuvole: { name: "Nuvole", author: "Krystian Zajdel", resolution: "5120 × 2880", license: "CC BY-SA 4.0", source: "https://github.com/KDE/plasma-workspace-wallpapers/tree/master/Nuvole" },
};
const designs = [
  { id: "unix", name: "Unix workstation", copy: "A front panel with numbered desks, labeled controls, and at-a-glance system readings." },
  { id: "home", name: "Home computer", copy: "A program cabinet with raised controls and colorful group icons." },
  { id: "vga", name: "VGA desktop", copy: "A compact directory with crisp rules and a persistent keyboard strip." },
];
const noteDefaults = [
  { id: "review", workspace: "work", title: "Review list", text: "Check the panel spacing.\nTry the menu with the keyboard.", color: "yellow", pinned: false },
  { id: "ideas", workspace: "work", title: "Ideas", text: "Keep room for the wallpaper.", color: "pink", pinned: false },
  { id: "listening", workspace: "media", title: "Listening list", text: "Blue hour\nField recordings", color: "mint", pinned: false },
  { id: "photos", workspace: "media", title: "Photo picks", text: "Pull three frames for the contact sheet.", color: "lilac", pinned: false },
];
const storageKey = "atlas-theme-study-notes-v1";
const shortcutActions = {
  F1: ["surface", "menu"], F2: ["surface", "apps"], F3: ["surface", "overview"],
  F4: ["surface", "dashboard"], F5: ["surface", "settings"], F6: ["surface", "status"],
};
const settingsPages = ["Appearance", "Display", "Input"];
const shortcuts = {
  menu: "Menu", apps: "Apps", overview: "Desks", dashboard: "Dash", settings: "Setup", status: "Status",
};

const esc = (value) => String(value).replace(/[&<>"']/g, (char) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[char]);
const $ = (selector) => document.querySelector(selector);

function button(action, value, content, { label, pressed, className = "", iconName, focus } = {}) {
  return `<button type="button" class="${className}" data-action="${action}" data-value="${value}"${label ? ` aria-label="${esc(label)}"` : ""}${pressed === undefined ? "" : ` aria-pressed="${pressed}"`}${focus ? " data-entry" : ""}>${iconName ? icon(iconName) : ""}${content}</button>`;
}

function readNotes() {
  try {
    const saved = JSON.parse(localStorage.getItem(storageKey));
    return noteDefaults.map((note) => {
      const edit = saved?.find((entry) => entry?.id === note.id);
      if (typeof edit?.title !== "string" || typeof edit?.text !== "string") return { ...note };
      return { ...note, title: edit.title.slice(0, 42), text: edit.text.slice(0, 240), pinned: edit.pinned === true };
    });
  } catch {
    return noteDefaults.map((note) => ({ ...note }));
  }
}

class Desktop {
  constructor(root, design, onChange = () => {}) {
    this.root = root;
    this.design = design;
    this.onChange = onChange;
    this.workspace = "work";
    this.surface = "desktop";
    this.running = Object.fromEntries(workspaceKeys.map((key) => [key, [...workspaces[key].running]]));
    this.status = "net";
    this.appearance = "original";
    this.wallpaper = "etching";
    this.paperStock = "paper";
    this.system = { volume: 62, muted: false, network: true, clock: "24", motion: true };
    this.settingsPage = "Appearance";
    this.notes = design.id === "paper" ? readNotes() : [];
    this.query = "";
    this.app = "";
    this.returnFocus = null;
    this.announcement = "";
    this.stayOnPage = false;
    this.root.innerHTML = `<div class="desktop" data-design="${design.id}"></div><div class="sr-only" role="status" aria-atomic="true"></div>`;
    this.stage = this.root.firstElementChild;
    this.live = this.root.lastElementChild;
    this.stage.setAttribute("role", "region");
    this.stage.setAttribute("aria-label", `${design.name} interactive desktop`);
    this.stage.tabIndex = 0;
    this.stage.addEventListener("click", (event) => {
      const target = event.target.closest("[data-action]");
      if (target) this.act(target.dataset.action, target.dataset.value, target);
    });
    this.stage.addEventListener("keydown", (event) => this.handleKey(event));
    this.stage.addEventListener("input", (event) => this.handleInput(event));
    this.stage.addEventListener("change", (event) => this.handleChange(event));
    this.render();
  }

  get paper() { return this.design.id === "paper"; }
  get ws() { return workspaces[this.workspace]; }
  get visibleNotes() { return this.notes.filter((note) => note.workspace === this.workspace); }
  get currentNote() { return this.visibleNotes.find((note) => note.id === this.noteId); }

  setWorkspace(key) {
    if (this.workspace === key) return;
    this.workspace = key;
    if (["note", "app"].includes(this.surface)) {
      this.surface = "desktop";
      this.returnFocus = null;
    }
    this.announcement = `${this.ws.name} workspace`;
  }

  setSurface(key) {
    if (key !== this.surface) this.query = "";
    this.surface = key;
  }

  act(action, value, trigger) {
    const activated = ["surface", "status", "note", "app"].includes(action);
    if ((activated || action === "group") && this.surface === "desktop" && trigger) {
      this.returnFocus = [trigger.dataset.action, trigger.dataset.value];
    }

    if (this.paper) {
      const cue = { workspace: "index", surface: "open", note: "open", close: "close", pin: "pin", status: "index" }[action];
      if (cue) paperSound.play(cue);
    }
    let focus = activated;
    switch (action) {
      case "sound":
        if (this.soundPending) return;
        this.soundPending = true;
        paperSound.toggle().finally(() => {
          this.soundPending = false;
          this.render({ fallback: ["sound", "paper"] });
        });
        return;
      case "workspace":
        this.setWorkspace(value);
        break;
      case "group":
        this.setWorkspace(value);
        this.setSurface("cabinet");
        focus = true;
        break;
      case "focus-workspace":
        this.setWorkspace(value);
        this.setSurface("desktop");
        focus = true;
        break;
      case "surface":
        this.setSurface(value);
        break;
      case "close": {
        const restore = this.returnFocus;
        this.returnFocus = null;
        this.setSurface("desktop");
        this.render();
        this.onChange();
        (this.findControl(restore) ?? this.findControl(["surface", "menu"]) ?? this.stage).focus({ preventScroll: true });
        return;
      }
      case "status":
        this.status = value;
        this.setSurface("status");
        break;
      case "settings":
        this.settingsPage = value;
        break;
      case "system":
        this.system[value] = !this.system[value];
        break;
      case "open-window": {
        const [workspace, app] = value.split("/");
        this.setWorkspace(workspace);
        this.openApp(app);
        focus = true;
        break;
      }
      case "app":
        this.openApp(value);
        break;
      case "note":
        this.noteId = value;
        this.setSurface("note");
        break;
      case "pin":
        this.currentNote.pinned = !this.currentNote.pinned;
        this.announcement = this.currentNote.pinned ? "Note pinned to this workspace" : "Note unpinned";
        this.saveNotes();
        break;
      default:
        return;
    }
    this.render({ entry: focus, fallback: trigger && [action, value] });
    this.onChange();
  }

  openApp(key) {
    this.app = key;
    if (!this.running[this.workspace].includes(key)) {
      this.running[this.workspace].push(key);
      this.announcement = `${apps[key].name} opened in ${this.ws.name}`;
    }
    this.setSurface("app");
  }

  findControl(pair) {
    if (!pair) return null;
    return this.stage.querySelector(`[data-action="${pair[0]}"][data-value="${pair[1]}"]`);
  }

  handleKey(event) {
    if (event.ctrlKey || event.altKey || event.metaKey || event.repeat) return;
    if (event.key === "Escape" && this.surface !== "desktop") {
      event.preventDefault();
      this.act("close");
      return;
    }
    if (event.target.matches("input, textarea, select")) {
      if (event.target.matches("[data-app-search]") && event.key === "ArrowDown") {
        const result = this.stage.querySelector("[data-app-results] button");
        if (result) {
          event.preventDefault();
          result.focus();
        }
      }
      return;
    }
    const row = event.target.closest("[data-list-nav]");
    if (row && ["ArrowDown", "ArrowUp", "Home", "End"].includes(event.key)) {
      const items = [...row.querySelectorAll("button")];
      const current = items.indexOf(document.activeElement);
      if (current >= 0 && items.length) {
        event.preventDefault();
        const next = { ArrowDown: (current + 1) % items.length, ArrowUp: (current + items.length - 1) % items.length, Home: 0, End: items.length - 1 };
        items[next[event.key]].focus();
      }
      return;
    }
    if (["1", "2"].includes(event.key)) {
      event.preventDefault();
      this.act("workspace", workspaceKeys[Number(event.key) - 1]);
      return;
    }
    if (this.design.id === "vga" && shortcutActions[event.key]) {
      event.preventDefault();
      this.act(...shortcutActions[event.key]);
    }
  }

  handleInput(event) {
    const target = event.target;
    if (target.matches("[data-app-search]")) {
      this.query = target.value;
      const results = this.stage.querySelector("[data-app-results]");
      results.innerHTML = this.appResults();
      drawIcons(results, this.design.id);
      this.live.textContent = `${results.querySelectorAll("button").length} matching apps`;
    }
    if (target.matches("[data-note-field]")) {
      this.currentNote[target.dataset.noteField] = target.value;
      this.saveNotes();
      this.stage.querySelector("[data-note-save]").textContent = this.noteSaveMessage();
      const tab = this.findControl(["note", this.noteId]);
      if (target.dataset.noteField === "title" && tab) {
        tab.querySelector("span").textContent = target.value.trim() || "Untitled note";
      }
    }
    if (target.matches("[data-volume]")) {
      this.system.volume = Number(target.value);
      this.stage.querySelector("[data-volume-label]").value = `${this.system.volume}%`;
    }
  }

  handleChange(event) {
    const field = event.target;
    if (field.matches("[data-volume]")) return;
    if (!field.matches("select[data-setting]")) return;
    const name = field.dataset.setting;
    if (name === "clock") this.system.clock = field.value;
    else this[name] = field.value;
    this.render({ setting: name });
    this.onChange();
  }

  saveNotes() {
    try {
      localStorage.setItem(storageKey, JSON.stringify(this.notes));
    } catch {
      this.stayOnPage = true;
    }
  }

  noteSaveMessage() {
    return this.stayOnPage ? "Edits are kept on this page until you close it." : "Edits are saved in this browser.";
  }

  render({ entry = false, fallback, setting } = {}) {
    const focus = document.activeElement;
    const previous = this.stage.contains(focus) && focus.dataset.action ? [focus.dataset.action, focus.dataset.value] : null;
    this.stage.dataset.appearance = this.appearance;
    this.stage.dataset.wallpaper = this.wallpaper;
    if (this.paper) this.stage.dataset.stock = this.paperStock;
    this.stage.dataset.motion = this.system.motion ? "system" : "reduced";
    this.stage.dataset.surface = this.surface;
    this.stage.innerHTML = this.paper ? this.paperDesktop() : this.retroDesktop();
    drawIcons(this.stage, this.design.id);
    this.live.textContent = this.announcement;
    this.announcement = "";
    const target = (entry && this.stage.querySelector("[data-entry]"))
      || (setting && this.stage.querySelector(`[data-setting="${setting}"]`))
      || this.findControl(previous) || this.findControl(fallback);
    if (target) target.focus({ preventScroll: true });
    else if (this.stage.contains(focus) || focus?.isConnected === false) this.stage.focus({ preventScroll: true });
  }

  workspaceButtons() {
    return workspaceKeys.map((key) => {
      const ws = workspaces[key];
      return button("workspace", key, `<span class="workspace-number">${ws.number}</span><span>${ws.name}</span>`, {
        pressed: this.workspace === key, className: "workspace-button",
      });
    }).join("");
  }

  statusControls() {
    const clock = this.system.clock === "24" ? "14:32" : "2:32 PM";
    return Object.entries(statusNames).map(([key, name]) => button("status", key,
      key === "clock" ? `<span>${clock}</span>` : "", { iconName: key, label: name, className: "status-button",
        pressed: this.surface === "status" && this.status === key })).join("");
  }

  panelControl(surface, glyph, label = surfaceNames[surface]) {
    return button("surface", surface, `<span>${label}</span>`, { label: surfaceNames[surface],
      iconName: glyph, className: "panel-control", pressed: this.surface === surface });
  }

  retroDesktop() {
    if (this.design.id === "unix") {
      return `<div class="retro-wall unix-wall">${this.retroMain()}<div class="unix-gauge" aria-hidden="true"><span>CPU</span><i></i><b>24%</b></div></div>
        <div class="retro-bar unix-bar">
          ${this.panelControl("menu", "menu", "Menu")}
          <div class="workspace-buttons" role="group" aria-label="Workspaces">${this.workspaceButtons()}</div>
          <div class="panel-actions">${this.panelControl("apps", "apps")}${this.panelControl("overview", "grid", "Desks")}${this.panelControl("dashboard", "dash", "Dash")}${this.panelControl("settings", "gear", "Setup")}</div>
          <div class="status-controls" role="group" aria-label="Status popouts">${this.statusControls()}</div>
        </div>`;
    }
    if (this.design.id === "home") {
      return `<div class="retro-wall home-wall">${this.retroMain()}</div>
        <div class="retro-bar home-bar">
          ${this.panelControl("menu", "menu", "Menu")}
          <div class="workspace-buttons" role="group" aria-label="Workspaces">${this.workspaceButtons()}</div>
          <div class="home-task">${button("surface", "cabinet", "<span>Cabinet</span>", { iconName: "files", pressed: this.surface === "cabinet" })}</div>
          <div class="status-controls" role="group" aria-label="Status popouts">${this.statusControls()}</div>
        </div>`;
    }
    return `<div class="vga-top">
        ${this.panelControl("menu", "menu", "Menu")}
        <div class="workspace-buttons" role="group" aria-label="Workspaces">${this.workspaceButtons()}</div>
        <div class="status-controls" role="group" aria-label="Status popouts">${this.statusControls()}</div>
      </div>
      <div class="retro-wall vga-wall">${this.retroMain()}</div>
      <div class="function-strip" role="group" aria-label="Function-key shortcuts">
        ${Object.entries(shortcutActions).map(([key, [, surface]]) => button("surface", surface, `<kbd>${key}</kbd><span>${shortcuts[surface]}</span>`, { label: `${surfaceNames[surface]} (${key})`, pressed: this.surface === surface })).join("")}
      </div>`;
  }

  retroMain() {
    if (this.surface !== "desktop") return this.window();
    if (this.design.id === "home") {
      return `<div class="home-desk">
        ${button("surface", "cabinet", "<span>Program cabinet</span>", { iconName: "files", className: "cabinet-icon" })}
        <section class="surface-window home-cabinet" aria-label="Program cabinet">
          <div class="window-title"><strong>${icon("files")}Program cabinet</strong></div>
          ${this.cabinetBody()}
        </section>
      </div>`;
    }
    if (this.design.id === "vga") {
      const unpinned = this.running[this.workspace].filter((key) => !this.ws.tools.includes(key));
      const entries = [...this.ws.tools, ...unpinned];
      return `<section class="surface-window directory" aria-label="Workspace directory">
        <div class="window-title"><strong>/DESK/${this.ws.name.toUpperCase()}</strong><span>${this.ws.tools.length} TOOLS</span></div>
        <div class="directory-head"><span>PROGRAM</span><span>STATUS</span></div>
        <div data-list-nav>${entries.map((key) => this.appButton(key, "directory-row")).join("")}</div>
        <div class="directory-foot">${this.running[this.workspace].length} windows open</div>
      </section>`;
    }
    return `<div class="unix-desk">
      <section class="surface-window unix-tools" aria-label="Workspace tools">
        <div class="window-title"><strong>${icon("grid")}Desk ${this.ws.number} / ${this.ws.name}</strong></div>
        <div class="unix-shelf" data-list-nav>${this.ws.tools.map((key) => this.appButton(key, "tool-tile")).join("")}</div>
        ${this.runningList()}
      </section>
    </div>`;
  }

  paperDesktop() {
    const pinned = this.visibleNotes.filter((note) => note.pinned);
    const soundState = paperSound.unavailable ? "Interface sounds unavailable"
      : paperSound.enabled ? "Interface sounds on" : "Interface sounds off";
    const sections = [
      ["desktop", "files"], ["menu", "menu", "Menu"], ["apps", "apps"], ["overview", "grid", "Desks"],
      ["dashboard", "dash"], ["settings", "gear"], ["status", "net"],
    ];
    return `<header class="paper-panel">
        <nav class="paper-navigation panel-actions" role="group" aria-label="Pastel Stationery surfaces">
          ${sections.map(([key, glyph, caption]) => this.panelControl(key, glyph, caption)).join("")}
        </nav>
        <div class="paper-system">
          <div class="workspace-buttons" role="group" aria-label="Workspaces">${this.workspaceButtons()}</div>
          <div class="status-controls" role="group" aria-label="Status popouts">${this.statusControls()}</div>
          ${button("sound", "paper", "", { label: soundState, iconName: "audio", className: "paper-sound", pressed: paperSound.enabled })}
        </div>
      </header>
      <div class="paper-field">
        <div class="paper-main">
          ${this.surface === "desktop" ? this.paperCover() : this.window()}
        </div>
        <aside class="paper-margin" aria-label="Workspace notes">
          <h3>Notes</h3>
          <div class="note-tabs" data-list-nav>${this.visibleNotes.map((note) => button("note", note.id,
            `<span>${esc(note.title.trim() || "Untitled note")}</span>${note.pinned ? icon("pin") : ""}`, {
              className: `note-tab note-${note.color}`,
              pressed: this.surface === "note" && this.noteId === note.id,
            })).join("")}</div>
          ${pinned.length ? `<div class="pinned-notes" aria-label="Pinned to ${this.ws.name}">${pinned.map((note) => button("note", note.id,
            `<strong>${esc(note.title.trim() || "Untitled note")}</strong><span>${esc(note.text)}</span>`, {
              label: `Open pinned note ${note.title.trim() || "Untitled note"}`, className: `pinned-note note-${note.color}`, iconName: "pin",
            })).join("")}</div>` : ""}
        </aside>
      </div>
      <footer class="paper-foot">
        <span>${this.ws.name} workspace</span>
        <span>${this.running[this.workspace].length} open windows</span>
      </footer>`;
  }

  paperCover() {
    const windows = this.running[this.workspace];
    return `<section class="paper-cover" aria-label="${this.ws.name} workspace tools">
      <div class="paper-heading">
        <p><time datetime="2026-12-04">Friday, 4 December</time></p>
        <h3>${this.ws.name}</h3>
      </div>
      ${this.wallpaper === "etching" ? '<img class="paper-etching" alt="" src="assets/shoreline-etching.webp" width="1300" height="702">' : ""}
      <div class="paper-shortcuts">
        <div><h4>Pinned tools</h4><div class="paper-links" data-list-nav>${this.ws.tools.map((key) =>
          button("app", key, apps[key].name, { className: "paper-link" })).join("")}</div></div>
        <div><h4>Open windows</h4><div class="paper-links" data-list-nav>${windows.map((key) =>
          button("app", key, apps[key].name, { className: "paper-link", label: `Focus ${apps[key].name}` })).join("")}</div></div>
      </div>
    </section>`;
  }

  cabinetBody() {
    return `<div class="cabinet-tabs" role="group" aria-label="Program groups">${workspaceKeys.map((key) => button("group", key, `<span>${workspaces[key].name}</span>`, {
        iconName: key === "work" ? "files" : "music", pressed: this.workspace === key, className: "cabinet-tab", focus: this.surface === "cabinet" && this.workspace === key,
      })).join("")}</div>
      <div class="cabinet-tray" data-list-nav>${this.ws.tools.map((key) => this.appButton(key, "tool-tile")).join("")}</div>
      ${this.runningList()}`;
  }

  runningList() {
    return `<div class="running-list"><span>Running</span><div>${this.running[this.workspace].map((key) => button("app", key, apps[key].name, { className: "running-chip", label: `Focus ${apps[key].name}` })).join("")}</div></div>`;
  }

  appButton(key, className) {
    const app = apps[key];
    const running = this.running[this.workspace].includes(key);
    const runningText = className === "directory-row" ? `<span class="app-state">${running ? "Running" : "Pinned"}</span>` : "";
    return button("app", key, `<span>${app.name}</span>${runningText}`, { iconName: key, className,
      label: `${app.name}, ${running ? "running" : "pinned tool"}` });
  }

  window() {
    const glyphs = { menu: "menu", apps: "apps", overview: "grid", dashboard: "dash", settings: "gear",
      status: this.status, cabinet: "files", note: "notes", app: this.app };
    const title = this.surface === "app" ? apps[this.app].name : (this.surface === "status" ? statusNames[this.status] : surfaceNames[this.surface]);
    const bodies = {
      menu: () => this.menu(), apps: () => this.appsPanel(), overview: () => this.overview(),
      dashboard: () => this.dashboard(), settings: () => this.settings(), status: () => this.statusPanel(),
      cabinet: () => this.cabinetBody(), note: () => this.note(), app: () => this.appWindow(),
    };
    return `<section class="surface-window open-window window-${this.surface}" aria-label="${title}">
      <div class="window-title"><strong>${icon(glyphs[this.surface])}${title}</strong>
        ${button("close", "desktop", "", { iconName: "close", label: `Close ${title}`, className: "close-button" })}
      </div>
      <div class="window-body">${bodies[this.surface]()}</div>
    </section>`;
  }

  menu() {
    const options = [
      ["apps", "apps", "Browse applications"], ["overview", "grid", "Switch workspaces"],
      ["dashboard", "dash", "System and media"], ["settings", "gear", "Desktop preferences"],
      ["status", "net", "Network, audio, and clock"],
    ];
    if (this.design.id === "home") options.splice(1, 0, ["cabinet", "files", "Pinned tools by workspace"]);
    const rows = `<div class="menu-list" data-list-nav>${options.map(([key, glyph, detail], index) =>
      button("surface", key, `<span><strong>${surfaceNames[key]}</strong><small>${detail}</small></span>`, {
        iconName: glyph, className: "menu-row", focus: index === 0,
      })).join("")}</div>`;
    if (!this.paper) return rows;
    return `<div class="paper-menu">
      ${rows}
      <section class="paper-register" aria-label="Open windows">
        <h4>Open in ${this.ws.name}</h4>
        <ul>${this.running[this.workspace].map((key) =>
          `<li>${button("app", key, apps[key].name, { className: "paper-link", label: `Focus ${apps[key].name}` })}</li>`).join("")}</ul>
      </section>
    </div>`;
  }

  appsPanel() {
    return `<label class="field-label">Find an application
      <input type="search" data-entry data-app-search value="${esc(this.query)}" placeholder="Search apps" autocomplete="off">
      </label><div class="menu-list app-results" data-list-nav data-app-results>${this.appResults()}</div>`;
  }

  appResults() {
    const query = this.query.trim().toLowerCase();
    const found = Object.entries(apps).filter(([, app]) => `${app.name} ${app.category}`.toLowerCase().includes(query));
    return found.length ? found.map(([key, app]) => button("app", key,
      `<span><strong>${app.name}</strong><small>${app.category}</small></span>`, { iconName: key, className: "menu-row" })).join("")
      : '<p class="empty">No applications match.</p>';
  }

  overview() {
    return `<div class="overview-grid">${workspaceKeys.map((key) => {
      const ws = workspaces[key];
      return `<section class="overview-desk">
        ${button("focus-workspace", key, `<span>${ws.number} · ${ws.name}</span>`, { focus: this.workspace === key, className: "overview-heading",
        label: `Switch to ${ws.name}${this.workspace === key ? ", active workspace" : ""}` })}
        <div data-list-nav>${this.running[key].map((app) => button("open-window", `${key}/${app}`, `<span>${apps[app].name}</span>`, {
          iconName: app, className: "window-tile",
        })).join("")}</div>
      </section>`;
    }).join("")}</div>`;
  }

  dashboard() {
    return `<div class="stat-grid">
       ${this.metric("CPU", "24%", "chip", 24)}${this.metric("Memory", "6.2 GB", "dash", 39)}
       ${this.metric("Weather", "18 °C", "sun")}
      </div>
      <div class="dashboard-track">${icon("music")}<span><strong>Blue hour</strong><small>Music · Side A</small></span>
        ${button("status", "audio", "Audio", { className: "soft-button", focus: true })}
      </div>`;
  }

  metric(name, reading, glyph, level) {
    return `<div class="metric">${icon(glyph)}<span>${name}</span><strong>${reading}</strong>${level ? `<meter min="0" max="100" value="${level}" aria-label="${name} usage"></meter>` : ""}</div>`;
  }

  settings() {
    const choices = settingsPages.map((name) => button("settings", name, name, {
      className: "tab-button", pressed: this.settingsPage === name, focus: this.settingsPage === name,
    })).join("");
    const panels = {
      Appearance: () => this.select("Accent palette", "appearance", this.appearance, { original: "Theme default", plum: "Plum", pine: "Pine" })
        + (this.paper ? this.select("Paper stock", "paperStock", this.paperStock, { paper: "Paper", ink: "Ink" }) : ""),
      Display: () => this.paper
        ? this.select("Wallpaper", "wallpaper", this.wallpaper, Object.fromEntries(Object.entries(wallpapers).map(([key, item]) => [key, item.name])))
        : '<div class="setting-row"><span>Preview display</span><strong>2560 × 1440</strong></div>',
      Input: () => this.toggle("Interface motion", "motion", this.system.motion, "System setting", "Reduced"),
    };
    return `<div class="tab-row" role="group" aria-label="Settings pages">${choices}</div>
      <div class="settings-content">${panels[this.settingsPage]()}</div>`;
  }

  select(label, field, selected, choices) {
    return `<label class="setting-row"><span>${label}</span><select data-setting="${field}">
      ${Object.entries(choices).map(([value, name]) => `<option value="${value}"${value === selected ? " selected" : ""}>${name}</option>`).join("")}
      </select></label>`;
  }

  toggle(label, key, active, on, off) {
    return `<div class="setting-row"><span>${label}</span>${button("system", key, active ? on : off, {
      label: `${label}, ${active ? on : off}`, pressed: active, className: "soft-button",
    })}</div>`;
  }

  statusPanel() {
    const tabs = Object.entries(statusNames).map(([key, label]) => button("status", key, label, {
      className: "tab-button", pressed: this.status === key, focus: this.status === key,
    })).join("");
    const content = {
      net: () => `<div class="status-detail">${icon("net")}<div><strong>Studio Ethernet</strong><small>${this.system.network ? "Connected · 1 Gb/s" : "Disconnected"}</small></div></div>
        ${this.toggle("Ethernet", "network", this.system.network, "On", "Off")}`,
      audio: () => `<div class="status-detail">${icon("audio")}<div><strong>Line out</strong><small>${this.system.muted ? "Muted" : "Analog stereo"}</small></div></div>
        <label class="volume-row"><span>Volume</span><input type="range" min="0" max="100" value="${this.system.volume}" data-volume>
          <output data-volume-label>${this.system.volume}%</output></label>
        ${this.toggle("Mute audio", "muted", this.system.muted, "Muted", "Unmuted")}`,
      clock: () => `<div class="status-detail clock-detail">${icon("clock")}<div><strong>${this.system.clock === "24" ? "14:32" : "2:32 PM"}</strong><small>Friday, December 4</small></div></div>
        ${this.select("Clock format", "clock", this.system.clock, { 24: "24 hour", 12: "12 hour" })}`,
    };
    return `<div class="tab-row" role="group" aria-label="Status popouts">${tabs}</div>${content[this.status]()}`;
  }

  note() {
    const note = this.currentNote;
    return `<div class="note-editor note-${note.color}">
      <label class="field-label">Title<input type="text" data-note-field="title" maxlength="42" value="${esc(note.title)}"></label>
      <label class="field-label">Note<textarea data-note-field="text" maxlength="240" rows="3" data-entry>${esc(note.text)}</textarea></label>
      <div class="note-actions">
        ${button("pin", note.id, note.pinned ? "Pinned to desk" : "Pin to desk", { iconName: "pin", pressed: note.pinned, className: "soft-button" })}
        ${button("close", "desktop", "Done", { iconName: "check", className: "soft-button" })}
      </div>
      <small data-note-save>${this.noteSaveMessage()}</small>
    </div>`;
  }

  appWindow() {
    const app = apps[this.app];
    return `<div class="app-preview">${icon(this.app)}<div><strong>${app.detail}</strong><small>${this.ws.name} workspace</small></div></div>
      ${button("close", "desktop", "Back to desktop", { className: "soft-button", focus: true })}`;
  }
}

const retroGrid = $("#retro-grid");
retroGrid.innerHTML = designs.map((design) => `<article class="retro-card" id="${design.id}-card">
  <header class="retro-card-head"><h3>${design.name}</h3>
    ${button("expand", design.id, icon("open"), { className: "expand-button", label: `Larger view of ${design.name}`, pressed: false })}
  </header>
  <div class="prototype-root" id="${design.id}-prototype"></div>
  <p>${design.copy}</p>
</article>`).join("");
drawIcons(retroGrid, "site");

const comparisonWorkspaces = $("#comparison-workspaces");
const comparisonSurfaces = $("#comparison-surfaces");
const paperCredit = $("#paper-credit");

function makeSwitch(element, action, keys, labels, select) {
  element.innerHTML = keys.map((key) => button(action, key, labels[key], { pressed: key === keys[0] })).join("");
  element.addEventListener("click", (event) => {
    const target = event.target.closest("[data-value]");
    if (target) select(target.dataset.value);
  });
}

function markSwitch(element, active) {
  for (const child of element.children) child.setAttribute("aria-pressed", child.dataset.value === active);
}

function syncComparison() {
  markSwitch(comparisonWorkspaces, retros.every((desktop) => desktop.workspace === retros[0].workspace) ? retros[0].workspace : "");
  markSwitch(comparisonSurfaces, retros.every((desktop) => desktop.surface === retros[0].surface) ? retros[0].surface : "");
}

function syncPaper() {
  const wall = wallpapers[paper.wallpaper];
  if (!wall.author) {
    paperCredit.textContent = "";
    paperCredit.hidden = true;
    return;
  }
  paperCredit.hidden = false;
  paperCredit.innerHTML = `Wallpaper · ${wall.name} by ${wall.author} · ${wall.resolution} · ${wall.license}. <a href="${wall.source}">KDE original</a> · <a href="assets/wallpaper-notices.txt">Wallpaper licenses</a>`;
}

const retros = designs.map((design) => new Desktop($(`#${design.id}-prototype`), design, syncComparison));
const paper = new Desktop($("#paper-prototype"), { id: "paper", name: "Pastel Stationery" }, syncPaper);

makeSwitch(comparisonWorkspaces, "compare-workspace", workspaceKeys, Object.fromEntries(workspaceKeys.map((key) => [key, workspaces[key].name])), (key) => {
  for (const desktop of retros) {
    desktop.setWorkspace(key);
    desktop.render();
  }
  syncComparison();
});
makeSwitch(comparisonSurfaces, "compare-surface", surfaceKeys, surfaceNames, (key) => {
  for (const desktop of retros) {
    desktop.setSurface(key);
    desktop.returnFocus = null;
    desktop.render();
  }
  syncComparison();
});
syncPaper();

retroGrid.addEventListener("click", (event) => {
  const target = event.target.closest('[data-action="expand"]');
  if (!target) return;
  const next = retroGrid.dataset.expanded === target.dataset.value ? "" : target.dataset.value;
  retroGrid.dataset.expanded = next;
  for (const toggle of retroGrid.querySelectorAll('[data-action="expand"]')) {
    const card = toggle.closest(".retro-card");
    const selected = toggle.dataset.value === next;
    card.hidden = Boolean(next) && !selected;
    toggle.setAttribute("aria-pressed", selected);
    toggle.setAttribute("aria-label", selected ? "Show all three retro directions" : `Larger view of ${card.querySelector("h3").textContent}`);
  }
});
