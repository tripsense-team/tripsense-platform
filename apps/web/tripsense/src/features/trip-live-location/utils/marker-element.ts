/**
 * DOM for the map markers. Everything user-supplied goes in through textContent, never innerHTML,
 * so a display name or flag label can never inject markup.
 */

export interface MemberMarkerOptions {
  color: string;
  initial: string;
  /** Text under the dot: the member's name, or "You" for yourself. */
  label: string;
  isSelf: boolean;
  moving: boolean;
  headingDeg: number | null;
  stale: boolean;
  /** The smaller pin without a name, for a map zoomed far out. */
  compact?: boolean;
}

/** Below this zoom the pins shrink and drop their names. */
export const COMPACT_BELOW_ZOOM = 13;

function el<K extends keyof HTMLElementTagNameMap>(
  tag: K,
  style: Partial<CSSStyleDeclaration>,
  text?: string,
): HTMLElementTagNameMap[K] {
  const node = document.createElement(tag);
  Object.assign(node.style, style);
  if (text !== undefined) node.textContent = text;
  return node;
}

const SVG_NS = "http://www.w3.org/2000/svg";

function svg(tag: string, attributes: Record<string, string | number>): SVGElement {
  const node = document.createElementNS(SVG_NS, tag);
  for (const [name, value] of Object.entries(attributes)) node.setAttribute(name, String(value));
  return node;
}

/**
 * A teardrop pin whose tip (the bottom centre of the element, anchor "bottom") is the position:
 * initial in the head, heading on a badge, name underneath.
 */
export function renderMemberMarker(root: HTMLElement, options: MemberMarkerOptions): HTMLElement {
  root.replaceChildren();
  root.setAttribute("data-live-member", "true");
  Object.assign(root.style, {
    pointerEvents: "auto",
    cursor: "pointer",
    opacity: options.stale ? "0.55" : "1",
  } satisfies Partial<CSSStyleDeclaration>);

  const radius = options.compact ? (options.isSelf ? 19 : 16) : options.isSelf ? 27 : 24;
  const margin = Math.ceil(radius * 0.4);
  const width = (radius + margin) * 2;
  const height = Math.ceil(radius * 2.55) + margin;
  const cx = width / 2;
  const cy = height - radius * 1.55;
  // The straight sides leave the tip and meet the head where they touch it.
  const touch = Math.acos(1 / 1.55);
  const dx = radius * Math.sin(touch);
  const dy = cy + radius * Math.cos(touch);

  const wrapper = el("div", { position: "relative", width: `${width}px`, height: `${height}px` });
  const pin = svg("svg", { width, height, viewBox: `0 0 ${width} ${height}` });
  pin.setAttribute("data-pin", options.compact ? "compact" : "full");
  pin.style.overflow = "visible";
  pin.style.filter = "drop-shadow(0 3px 4px rgba(0,0,0,.35))";
  if (options.isSelf) {
    pin.appendChild(svg("circle", { cx, cy: height, r: radius * 0.72, fill: options.color, opacity: 0.24 }));
  }
  const body = svg("path", {
    d: `M ${cx} ${height} L ${cx - dx} ${dy} A ${radius} ${radius} 0 1 1 ${cx + dx} ${dy} Z`,
    fill: options.color,
    stroke: "#fff",
    "stroke-width": options.isSelf ? 3.5 : 2.5,
    "stroke-linejoin": "round",
  });
  body.setAttribute("data-pin-body", "true");
  pin.appendChild(body);
  pin.appendChild(svg("circle", { cx, cy, r: radius * 0.7, fill: "#fff" }));
  const initial = svg("text", {
    x: cx,
    y: cy,
    fill: options.color,
    "font-size": radius * 0.92,
    "font-weight": 900,
    "text-anchor": "middle",
    "dominant-baseline": "central",
  });
  initial.textContent = options.initial;
  pin.appendChild(initial);

  if (options.headingDeg !== null) {
    const size = radius * 0.44;
    const x = cx + radius * 0.82;
    const y = cy - radius * 0.72;
    const heading = Math.round(options.headingDeg);
    const badge = svg("g", { transform: `translate(${x} ${y})` });
    badge.appendChild(svg("circle", { r: size + 1, fill: "#fff" }));
    const arrow = svg("path", {
      d: `M 0 ${-size * 0.82} L ${size * 0.62} ${size * 0.66} L 0 ${size * 0.3} L ${-size * 0.62} ${size * 0.66} Z`,
      fill: options.color,
      // Faded when standing still: the way they were last heading.
      opacity: options.moving ? 1 : 0.45,
      transform: `rotate(${heading})`,
    });
    arrow.setAttribute("data-heading", String(heading));
    badge.appendChild(arrow);
    pin.appendChild(badge);
  }
  wrapper.appendChild(pin);

  if (!options.compact) {
    wrapper.appendChild(
      el(
        "div",
        {
          position: "absolute",
          top: `${height + (options.isSelf ? Math.ceil(radius * 0.72) + 2 : 6)}px`,
          left: "50%",
          transform: "translateX(-50%)",
          maxWidth: "130px",
          overflow: "hidden",
          textOverflow: "ellipsis",
          whiteSpace: "nowrap",
          padding: "1px 8px",
          borderRadius: "9999px",
          background: options.isSelf ? options.color : "#fff",
          color: options.isSelf ? "#fff" : "#1f2937",
          fontSize: "13px",
          fontWeight: "800",
          boxShadow: "0 1px 4px rgba(0,0,0,.25)",
        },
        options.label,
      ),
    );
  }
  root.appendChild(wrapper);
  return root;
}

export function renderMeetupMarker(root: HTMLElement, label: string | null): HTMLElement {
  root.replaceChildren();
  root.setAttribute("data-live-meetup", "true");
  Object.assign(root.style, {
    display: "flex",
    flexDirection: "column",
    alignItems: "center",
  } satisfies Partial<CSSStyleDeclaration>);
  const flag = el("div", { position: "relative", width: "30px", height: "40px" });
  flag.appendChild(
    el("div", {
      position: "absolute",
      left: "6px",
      top: "0",
      width: "3px",
      height: "40px",
      background: "#374151",
      borderRadius: "2px",
    }),
  );
  flag.appendChild(
    el("div", {
      position: "absolute",
      left: "9px",
      top: "2px",
      width: "20px",
      height: "15px",
      background: "#E8590C",
      clipPath: "polygon(0 0, 100% 25%, 100% 75%, 0 100%)",
    }),
  );
  root.appendChild(flag);
  if (label) {
    root.appendChild(
      el(
        "div",
        {
          marginTop: "2px",
          maxWidth: "140px",
          overflow: "hidden",
          textOverflow: "ellipsis",
          whiteSpace: "nowrap",
          padding: "1px 8px",
          borderRadius: "9999px",
          background: "#E8590C",
          color: "#fff",
          fontSize: "11px",
          fontWeight: "700",
        },
        label,
      ),
    );
  }
  return root;
}

export function renderPickMarker(root: HTMLElement): HTMLElement {
  root.replaceChildren();
  root.setAttribute("data-live-pick", "true");
  Object.assign(root.style, {
    width: "18px",
    height: "18px",
    borderRadius: "9999px",
    border: "3px solid #E8590C",
    background: "rgba(232,89,12,.25)",
  } satisfies Partial<CSSStyleDeclaration>);
  return root;
}
