import React from "react";
import {
  AbsoluteFill,
  useCurrentFrame,
  useVideoConfig,
  interpolate,
} from "remotion";

type Chapter = { start: number; label: string };

type ChapterBarProps = {
  chapters: string;
  overlayColor: string;
  dividerColor: string;
  labelColor: string;
  fontFamily: string;
};

const STRIP_X = 40;
const STRIP_W = 1000;
const STRIP_Y = 1598;
const STRIP_H = 66;
const MIN_FONT = 16;
const MAX_FONT = 28;

function parseChapters(raw: string): Chapter[] {
  try {
    const arr = JSON.parse(raw);
    if (Array.isArray(arr) && arr.length > 0) {
      const clean = arr
        .map((c: any) => ({
          start: Number(c && c.start),
          label: String((c && c.label) ?? ""),
        }))
        .filter((c: Chapter) => Number.isFinite(c.start) && c.start >= 0)
        .sort((a: Chapter, b: Chapter) => a.start - b.start);
      if (clean.length > 0) return clean;
    }
  } catch (err) {
    // fall through to a single-chapter fallback
  }
  return [{ start: 0, label: "进度" }];
}

// Approximate advance width in em: CJK/full-width glyphs are ~1em, latin ~0.56em.
function textUnits(label: string): number {
  let units = 0;
  for (const ch of Array.from(label)) {
    const code = ch.codePointAt(0) ?? 0;
    units += code >= 0x2e80 && code <= 0xffef ? 1 : 0.56;
  }
  return Math.max(0.6, units);
}

export default function ChapterBar({ item }: { item: { props: ChapterBarProps } }) {
  const frame = useCurrentFrame();
  const { fps, durationInFrames } = useVideoConfig();
  const time = frame / fps;
  const durationSeconds = Math.max(0.001, durationInFrames / fps);

  const p = (item.props || {}) as Partial<ChapterBarProps>;
  const chapters = parseChapters(p.chapters ?? "");
  const overlayColor = p.overlayColor || "#8C8C8C";
  const dividerColor = p.dividerColor || "#FFFFFF";
  const labelColor = p.labelColor || "#FFFFFF";
  const fontFamily = p.fontFamily || "Noto Sans SC";

  const denom = Math.max(1, durationInFrames - 1);
  const progress = Math.min(1, Math.max(0, frame / denom));

  const starts = chapters.map((c) => Math.min(durationSeconds, Math.max(0, c.start)));
  const ends = chapters.map((c, i) =>
    i < chapters.length - 1 ? Math.min(durationSeconds, Math.max(0, starts[i + 1])) : durationSeconds,
  );

  const enter = interpolate(time, [0, 0.35], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });

  const overlayW = progress * STRIP_W;
  const rgb = hexToRgb(overlayColor);
  const dividerRgb = hexToRgb(dividerColor);

  return (
    <AbsoluteFill style={{ backgroundColor: "transparent" }}>
      <div
        style={{
          position: "absolute",
          left: STRIP_X,
          top: STRIP_Y,
          width: STRIP_W,
          height: STRIP_H,
          opacity: enter,
        }}
      >
        {/* chapter labels, one per duration-proportional segment */}
        {chapters.map((c, i) => {
          const segStart = (starts[i] / durationSeconds) * STRIP_W;
          const segEnd = (ends[i] / durationSeconds) * STRIP_W;
          const segW = Math.max(1, segEnd - segStart);
          const units = textUnits(c.label);
          const fontSize = Math.max(
            MIN_FONT,
            Math.min(MAX_FONT, Math.floor((segW - 16) / units)),
          );
          return (
            <div
              key={`label-${i}`}
              style={{
                position: "absolute",
                left: segStart,
                top: 0,
                width: segW,
                height: STRIP_H,
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                overflow: "hidden",
              }}
            >
              <div
                style={{
                  fontFamily: `"${fontFamily}", sans-serif`,
                  fontWeight: 700,
                  fontSize,
                  lineHeight: 1.15,
                  whiteSpace: "nowrap",
                  color: labelColor,
                  WebkitTextStroke: "5px rgba(0,0,0,0.85)",
                  textShadow: "0 2px 6px rgba(0,0,0,0.95), 0 0 2px rgba(0,0,0,0.9)",
                  paintOrder: "stroke fill",
                }}
              >
                {c.label}
              </div>
            </div>
          );
        })}

        {/* semi-gray progress overlay covering the played part */}
        <div
          style={{
            position: "absolute",
            left: 0,
            top: 0,
            width: overlayW,
            height: STRIP_H,
            backgroundColor: `rgba(${rgb.r},${rgb.g},${rgb.b},0.34)`,
          }}
        />

        {/* divider lines at chapter boundaries (above the overlay) */}
        {chapters.map((c, i) => {
          if (i === 0) return null;
          const x = (starts[i] / durationSeconds) * STRIP_W;
          return (
            <div
              key={`div-${i}`}
              style={{
                position: "absolute",
                left: Math.round(x) - 1,
                top: STRIP_H / 2 - (STRIP_H * 0.72) / 2,
                width: 2,
                height: STRIP_H * 0.72,
                backgroundColor: `rgba(${dividerRgb.r},${dividerRgb.g},${dividerRgb.b},0.9)`,
                boxShadow: "0 0 3px rgba(0,0,0,0.9)",
              }}
            />
          );
        })}
      </div>
    </AbsoluteFill>
  );
}

function hexToRgb(hex: string): { r: number; g: number; b: number } {
  const m = /^#?([0-9a-fA-F]{6})$/.exec(String(hex).trim());
  if (!m) return { r: 140, g: 140, b: 140 };
  const v = parseInt(m[1], 16);
  return { r: (v >> 16) & 255, g: (v >> 8) & 255, b: v & 255 };
}
