// Original 24-unit icon drawings. The stationery renderer uses staggered
// strokes and loose hatching to evoke a colored pencil on paper.
const shapes = {
  apps:  ['M3 4H10V10H3Z M14 4H21V10H14Z M3 14H10V20H3Z M14 14H21V20H14Z', '', '#b190dc'],
  menu:  ['M3 7H21V17H3Z', 'M7 11H8 M11 11H12 M15 11H17 M8 14H16', '#edbd71'],
  files: ['M2.5 7L8 7 10 9 21 9 20 19 3 19Z', 'M3.5 7V5H10L12 7H20V9 M6 13H14', '#e8b956'],
  term:  ['M3 5L21 5 21 19 3 19Z', 'M7 9L10 12 7 15 M13 15H17', '#99cdb1'],
  web:   ['M12 3A9 9 0 1 1 11.99 3Z', 'M3.6 9H20.4 M3.6 15H20.4 M12 3C7 7 7 17 12 21C17 17 17 7 12 3Z', '#8cc7e7'],
  edit:  ['M5 3H16L20 7V20H5Z', 'M16 3V7H20 M8 10H15 M8 13H17 M8 16H13', '#c7b1e8'],
  music: ['M9 6L19 4 19 15 15 18 12 17 13 14 17 13 17 8 10 9 10 18 6 21 3 19 4 17 8 16Z', '', '#dd9bb0'],
  video: ['M3 6H21V18H3Z', 'M10 9L15 12 10 15Z M6 6V18 M18 6V18', '#efae83'],
  photo: ['M3 5H21V19H3Z', 'M4 17L8 12 11 15 15 10 20 16 M8 9H9', '#a1cfa4'],
  notes: ['M5 3L20 4 19 16 14 21 4 20Z', 'M14 21V16H19 M8 8L16 9 M8 12L14 12.5 M8 16L12 16.2', '#edc864'],
  grid:  ['M3 5H21V19H3Z', 'M12 5V19 M3 12H21', '#b1b9ee'],
  dash:  ['M3 5H21V19H3Z', 'M6 15L10 11 13 14 18 8', '#a5c8ad'],
  gear:  ['M10 3H14L15 6 18 5 20 8 18 10 19 13 21 14 19 18 16 17 14 19 14 21H10L9 18 6 19 4 16 6 13 5 10 3 9 5 5 8 6Z', 'M12 9A3 3 0 1 1 11.99 9Z', '#d6b1cc'],
  net:   ['', 'M3 9Q12 2 21 9 M6 13Q12 8 18 13 M9 17Q12 14 15 17 M12 20H12.2', '#a4b9e7'],
  audio: ['M4 10H8L12 6V18L8 14H4Z', 'M15 9Q19 12 15 15 M17.5 6Q24 12 17.5 18', '#edb7ac'],
  clock: ['M12 3A9 9 0 1 1 11.99 3Z', 'M12 7V12L16 14', '#e7ca86'],
  pin:   ['M13 3L20 10 16 11 14 15 9 10 13 7Z', 'M11 13L4 20', '#d594ae'],
  close: ['', 'M7 7L17 17 M7 17L17 7', ''],
  open:  ['', 'M5 10V5H10 M14 5H19V10 M19 14V19H14 M10 19H5V14', ''],
  check: ['', 'M5 12L10 17 19 7', ''],
  sun:   ['M12 8A4 4 0 1 1 11.99 8Z', 'M12 3V5 M12 19V21 M3 12H5 M19 12H21 M5 5L7 7 M17 17L19 19 M5 19L7 17 M17 7L19 5', '#eac664'],
  chip:  ['M7 7H17V17H7Z', 'M10 10H14V14H10Z M4 9H7 M4 15H7 M17 9H20 M17 15H20 M9 4V7 M15 4V7 M9 17V20 M15 17V20', '#b7bfe8'],
};

export function icon(name) {
  return `<canvas class="glyph" width="72" height="72" data-icon="${name}" aria-hidden="true"></canvas>`;
}

export function drawIcons(container, style) {
  for (const canvas of container.querySelectorAll("canvas[data-icon]")) {
    const [fill, line, pigment] = shapes[canvas.dataset.icon];
    const ctx = canvas.getContext("2d");
    const ink = getComputedStyle(canvas).color;
    const pencil = style === "paper";
    const colorful = style === "home" || style === "unix";
    ctx.scale(3, 3);
    ctx.lineJoin = pencil || style === "site" ? "round" : "miter";
    ctx.lineCap = pencil || style === "site" ? "round" : "square";
    ctx.lineWidth = pencil ? 1.25 : 1.65;
    ctx.fillStyle = colorful ? pigment : "transparent";
    ctx.strokeStyle = ink;
    if (fill) {
      const silhouette = new Path2D(fill);
      if (colorful) ctx.fill(silhouette);
      ctx.stroke(silhouette);
      if (pencil) {
        ctx.save();
        ctx.clip(silhouette);
        ctx.globalAlpha = .23;
        ctx.lineWidth = .37;
        for (let x = -16; x < 24; x += 2.35) {
          ctx.beginPath();
          ctx.moveTo(x, 22);
          ctx.lineTo(x + 17, 3 + (x % 3) * .55);
          ctx.stroke();
        }
        ctx.restore();
        ctx.save();
        ctx.translate(.32, -.3);
        ctx.globalAlpha = .45;
        ctx.lineWidth = .55;
        ctx.stroke(silhouette);
        ctx.restore();
      }
    }
    if (line) ctx.stroke(new Path2D(line));
  }
}
