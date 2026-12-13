/* Interface symbols use a common 24 × 24 coordinate grid. */
const icons = {
  lantern:
    '<path d="M9 2h6m-4 0v3m2-3v3M6 9l3-4h6l3 4m-12 0h12v11H6zm3 11v2m6-2v2M9 12v5m6-5v5"/>',
  map: '<path d="m3 6 6-3 6 3 6-3v15l-6 3-6-3-6 3V6zm6-3v15m6-12v15"/>',
  compass:
    '<circle cx="12" cy="12" r="9"/><path d="m15.5 8.5-2 5-5 2 2-5 5-2Z"/>',
  book: '<path d="M4 5a2 2 0 0 1 2-2h13v18H6a2 2 0 0 1 0-4h13M8 7h7m-7 4h5"/>',
  grid: '<rect x="4" y="4" width="6" height="6" rx="1"/><rect x="14" y="4" width="6" height="6" rx="1"/><rect x="4" y="14" width="6" height="6" rx="1"/><rect x="14" y="14" width="6" height="6" rx="1"/>',
  wifi: '<path d="M2 9a16 16 0 0 1 20 0M5.5 12.5a10 10 0 0 1 13 0M9 16a4.5 4.5 0 0 1 6 0"/><circle cx="12" cy="20" r=".8" fill="currentColor" stroke="none"/>',
  ethernet:
    '<path d="M8 3h8v4h3v8l-4 4H9l-4-4V7h3V3zm2 0v3m4-3v3m-4 13v2m4-2v2M8 10h8m-7 3h6"/>',
  audio:
    '<path d="M3 9h4l5-4v14l-5-4H3V9Zm13 0a4 4 0 0 1 0 6m2.5-8.5a7.7 7.7 0 0 1 0 11"/>',
  muted: '<path d="M3 9h4l5-4v14l-5-4H3V9Zm13 1 5 5m0-5-5 5"/>',
  update: '<path d="M12 3v12m-5-5 5 5 5-5M4 15v5h16v-5"/>',
  clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  bell: '<path d="M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9zm-8 12a2 2 0 0 0 4 0"/>',
  battery:
    '<rect x="2.5" y="7" width="17" height="10" rx="2"/><path d="M22 10v4M6 10v4m3-4v4m3-4v4"/>',
  search: '<circle cx="10.5" cy="10.5" r="6.5"/><path d="m16 16 4 4"/>',
  settings:
    '<path d="M4 6h8m4 0h4M4 12h3m4 0h9M4 18h11m4 0h1"/><circle cx="14" cy="6" r="2"/><circle cx="9" cy="12" r="2"/><circle cx="17" cy="18" r="2"/>',
  windows:
    '<rect x="3" y="4" width="11" height="9" rx="1"/><rect x="10" y="11" width="11" height="9" rx="1"/>',
  terminal:
    '<rect x="3" y="4" width="18" height="16" rx="2"/><path d="m7 9 3 3-3 3m6 0h4"/>',
  folder:
    '<path d="M3 8V6a2 2 0 0 1 2-2h5l2 3h7a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8Z"/>',
  globe:
    '<circle cx="12" cy="12" r="9"/><ellipse cx="12" cy="12" rx="4" ry="9"/><path d="M3 12h18"/>',
  music:
    '<path d="M9 18V5l11-2v13M9 9l11-2"/><ellipse cx="6" cy="18" rx="3" ry="2.5"/><ellipse cx="17" cy="16" rx="3" ry="2.5"/>',
  cpu: '<rect x="6" y="6" width="12" height="12" rx="1"/><path d="M10 10h4v4h-4zm0-7v3m4-3v3m-4 12v3m4-3v3m4-11h3m-3 4h3M3 10h3m-3 4h3"/>',
  sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1.5 1.5m11 11L19 19M5 19l1.5-1.5m11-11L19 5"/>',
  lock: '<rect x="5" y="10" width="14" height="11" rx="2"/><path d="M8 10V7a4 4 0 0 1 8 0v3m-4 5v2"/>',
  check: '<path d="m5 12 4 4L19 6"/>',
  close: '<path d="m6 6 12 12M6 18 18 6"/>',
  play: '<path d="m8 5 11 7-11 7V5Z"/>',
  pause: '<path d="M9 5v14m6-14v14"/>',
  skip: '<path d="m5 6 10 6-10 6V6zm14 0v12"/>',
  monitor:
    '<rect x="3" y="4" width="18" height="13" rx="2"/><path d="M12 17v4m-4 0h8"/>',
  inbox: '<path d="M4 9 7 4h10l3 5 1 4v6H3v-6l1-4zm-1 4h6l1 3h4l1-3h6"/>',
  star: '<path d="m12 3 2.7 5.5 6.1.9-4.4 4.3 1 6.1-5.4-2.9-5.4 2.9 1-6.1-4.4-4.3 6.1-.9L12 3Z"/>',
  chevron: '<path d="m9 6 6 6-6 6"/>',
  chevronDown: '<path d="m6 9 6 6 6-6"/>',
  spark:
    '<path d="M12 2a10 10 0 0 0 10 10 10 10 0 0 0-10 10A10 10 0 0 0 2 12 10 10 0 0 0 12 2Z"/>',
  minimize: '<path d="M6 12h12"/>',
  maximize: '<path d="M4 9V4h5m6 0h5v5m0 6v5h-5m-6 0H4v-5"/>',
  flame:
    '<path d="M13 3c1 5-3 6-2 10 2-1 3-2 4-4 3 3 4 5 3 8a6 6 0 0 1-12 0c-1-5 4-7 4-11 1 1 2 2 2 4 2-2 2-4 1-7Z"/>',
};

// Dedicated handheld-style device symbols on an integer 24-unit grid.
const devices = {
  memory:
    '<path d="M2 7h20v10H2zM5 10h3v4H5zm6 0h3v4h-3zm6 0h2v4h-2zm-12 7v2m4-2v2m4-2v2m4-2v2"/>',
  storage: '<path d="M3 7h18v13H3zm3 0V4h12v3M6 16h6m4 0h2"/>',
  wifi: '<path d="M2 7h3V5h4V3h6v2h4v2h3M5 12h3v-2h3V8h2v2h3v2h3M9 16h2v-2h2v2h2"/><path d="M11 20h2v2h-2Z" fill="currentColor" stroke="none"/>',
  ethernet: '<path d="M9 3h6v4h4v10h-3v3H8v-3H5V7h4zm-1 8v3m4-3v3m4-3v3"/>',
  audio:
    '<path d="M3 9h4V7h3V5h2v14h-2v-2H7v-2H3zM16 9h2v6h-2m4-9v2h2v8h-2v2"/>',
  muted: '<path d="M3 9h4V7h3V5h2v14h-2v-2H7v-2H3zM16 9l5 6m0-6-5 6"/>',
  update: '<path d="M12 3v12m-5-5h2v2h2v2h2v-2h2v-2h2M4 15v5h16v-5"/>',
  clock: '<path d="M8 3h8v2h3v3h2v8h-2v3h-3v2H8v-2H5v-3H3V8h2V5h3zm4 4v5h5"/>',
  bell: '<path d="M10 4h4v2h3v8h2v3H5v-3h2V6h3zm0 16h4"/>',
  battery: '<path d="M2 7h17v3h3v4h-3v3H2zm4 3v4m4-4v4m4-4v4"/>',
  compass:
    '<path d="M9 3h6v3h3v3h3v6h-3v3h-3v3H9v-3H6v-3H3V9h3V6h3zm6 5-2 6-5 2 2-6z"/>',
  folder: '<path d="M3 6h7l2 2h9v11H3zM3 11h18"/>',
};

function icon(name) {
  const shape = devices[name] || icons[name];
  const join = devices[name] ? "miter" : "round";
  return (
    '<svg aria-hidden="true" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="' +
    (devices[name] ? "square" : "round") +
    '" stroke-linejoin="' +
    join +
    '">' +
    shape +
    "</svg>"
  );
}
