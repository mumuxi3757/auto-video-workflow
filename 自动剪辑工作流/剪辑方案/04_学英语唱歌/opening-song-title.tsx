import React from "react";
import {
  AbsoluteFill,
  Easing,
  interpolate,
  useCurrentFrame,
  useVideoConfig,
} from "remotion";

/**
 * 「04_学英语唱歌」系列统一双行开头片头模板（2026-12-26 首期 1oneday 主人最终拍板定型）
 * 画布：5.8 寸 1080×2340 竖屏 @ 60fps；时长：5.00s（5000000 µs / 300 帧），置于 V2 轨 startFrame=0
 * 默认尺寸与位置已按主人最终手调基准（v5 × scale 1.11655, dy -10.10px）精确固化，以后每期仅需修改 songTitle 即可零手调复用：
 * - 上行：—— 听歌学英语 ——（72px 思源宋体加粗 800 + 明亮琥珀暖金 #FFCC4D + 3.4px 深暖棕描边 #2E1A0C + 扎实暖棕投影 + 72px 暖金渐变细线）
 * - 下行：《歌名》（132px Playfair Display 现代粗衬线 + 思源宋体书名号 + 纯净暖白 #FFFDF8 + 2.5px 细腻深暖棕柔边 + 电影级柔影）
 * - 位置：topPx=266（绘制区间约 y=272–524px，顶部 210px 黑边下方 62px，零遮挡人物额头与眼睛）
 * - 时序：0.50s 柔缓错落淡入上浮 → 3.00s 清晰停留 → 1.50s 整体平滑慢渐出消散
 */
type OpeningSongTitleProps = {
  seriesLabel: string;
  songTitle: string;
  seriesFontFamily: string;
  titleFontFamily: string;
  seriesFontSize: number;
  titleFontSize: number;
  topPx: number;
  seriesTextColor: string;
  titleTextColor: string;
  strokeColor: string;
  fadeInSec: number;
  holdSec: number;
  fadeOutSec: number;
};

export default function OpeningSongTitle({
  item,
}: {
  item: { props: OpeningSongTitleProps };
}) {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const time = frame / fps;

  const props = item.props;
  const seriesLabel = props.seriesLabel ?? "听歌学英语";
  const songTitle = props.songTitle ?? "《One Day》";
  const seriesFontFamily = props.seriesFontFamily;
  const titleFontFamily = props.titleFontFamily;
  const seriesFontSize = Number(props.seriesFontSize ?? 72);
  const titleFontSize = Number(props.titleFontSize ?? 132);
  const topPx = Number(props.topPx ?? 266);
  const seriesTextColor = props.seriesTextColor;
  const titleTextColor = props.titleTextColor;
  const strokeColor = props.strokeColor;
  const fadeInSec = Math.max(0.1, Number(props.fadeInSec ?? 0.5));
  const holdSec = Math.max(0.1, Number(props.holdSec ?? 3.0));
  const fadeOutSec = Math.max(0.1, Number(props.fadeOutSec ?? 1.5));

  const holdEnd = fadeInSec + holdSec;
  const outEnd = holdEnd + fadeOutSec;

  // 上行系列标识轻柔淡入（0 ~ 0.85 * fadeInSec）
  const seriesEnter = interpolate(time, [0, fadeInSec * 0.85], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
    easing: Easing.bezier(0.16, 1, 0.3, 1),
  });

  // 下行主歌名轻柔错落 0.08s 跟进淡入（0.08s ~ fadeInSec）
  const stagger = Math.min(0.08, fadeInSec * 0.25);
  const titleEnter = interpolate(time, [stagger, fadeInSec], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
    easing: Easing.bezier(0.16, 1, 0.3, 1),
  });

  // 整体同步平滑慢渐出（holdEnd ~ outEnd，1.50s）
  const exitProgress = interpolate(time, [holdEnd, outEnd], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
    easing: Easing.inOut(Easing.cubic),
  });

  const groupOpacity = Math.max(0, Math.min(1, 1 - exitProgress));
  const groupTranslateY = -exitProgress * 12;
  const groupScale = 1 + exitProgress * 0.014;
  const blurPx = exitProgress * 3.5;

  const seriesOpacity = Math.max(0, Math.min(1, seriesEnter));
  const seriesTranslateY = (1 - seriesEnter) * 12;
  const lineScaleX = 0.25 + seriesEnter * 0.75;

  const titleOpacity = Math.max(0, Math.min(1, titleEnter));
  const titleTranslateY = (1 - titleEnter) * 16;
  const titleScale = 0.97 + titleEnter * 0.03;

  const rawTitle = String(songTitle);
  const hasBookQuotes =
    rawTitle.startsWith("《") && rawTitle.endsWith("》") && rawTitle.length > 2;
  const innerTitle = hasBookQuotes ? rawTitle.slice(1, -1) : rawTitle;
  const showSeries = String(seriesLabel).trim().length > 0;

  return (
    <AbsoluteFill style={{ backgroundColor: "transparent" }}>
      <div
        style={{
          position: "absolute",
          left: 10,
          top: topPx - 36,
          width: 1060,
          paddingTop: 36,
          paddingBottom: 42,
          display: "flex",
          flexDirection: "column",
          alignItems: "center",
          justifyContent: "flex-start",
          gap: 16,
          opacity: groupOpacity,
          transform: `translateY(${groupTranslateY.toFixed(2)}px) scale(${groupScale.toFixed(4)})`,
          filter: blurPx > 0.05 ? `blur(${blurPx.toFixed(2)}px)` : "none",
          // 无边界柔和暖深棕径向柔晕，温柔托住明亮背景，绝无色块/胶囊边界
          background:
            "radial-gradient(ellipse 72% 62% at 50% 50%, rgba(30, 18, 9, 0.42) 0%, rgba(30, 18, 9, 0.16) 54%, rgba(30, 18, 9, 0) 100%)",
          willChange: "opacity, transform, filter",
        }}
      >
        {showSeries ? (
          <div
            style={{
              display: "inline-flex",
              alignItems: "center",
              justifyContent: "center",
              gap: 22,
              opacity: seriesOpacity,
              transform: `translateY(${seriesTranslateY.toFixed(2)}px)`,
            }}
          >
            {/* 左侧琥珀暖金渐变细线 */}
            <span
              style={{
                width: 72,
                height: 2.8,
                borderRadius: 2,
                background: `linear-gradient(90deg, rgba(255,204,77,0) 0%, ${seriesTextColor} 100%)`,
                opacity: 0.96,
                boxShadow:
                  "0 2px 8px rgba(32, 16, 6, 0.78), 0 0 3px rgba(32, 16, 6, 0.65)",
                transform: `scaleX(${lineScaleX.toFixed(3)})`,
                transformOrigin: "right center",
                flexShrink: 0,
              }}
            />

            <span
              style={{
                fontFamily: `"${seriesFontFamily}", "Noto Serif SC", serif`,
                fontWeight: 800,
                fontSize: seriesFontSize,
                lineHeight: 1.22,
                letterSpacing: "0.22em",
                paddingLeft: "0.22em",
                whiteSpace: "nowrap",
                color: seriesTextColor,
                WebkitTextStroke: `3.4px ${strokeColor}`,
                paintOrder: "stroke fill",
                textShadow:
                  "0 2px 6px rgba(32, 16, 6, 0.90), 0 5px 18px rgba(32, 16, 6, 0.66), 0 0 2px rgba(32, 16, 6, 0.85)",
              }}
            >
              {seriesLabel}
            </span>

            {/* 右侧琥珀暖金渐变细线 */}
            <span
              style={{
                width: 72,
                height: 2.8,
                borderRadius: 2,
                background: `linear-gradient(270deg, rgba(255,204,77,0) 0%, ${seriesTextColor} 100%)`,
                opacity: 0.96,
                boxShadow:
                  "0 2px 8px rgba(32, 16, 6, 0.78), 0 0 3px rgba(32, 16, 6, 0.65)",
                transform: `scaleX(${lineScaleX.toFixed(3)})`,
                transformOrigin: "left center",
                flexShrink: 0,
              }}
            />
          </div>
        ) : null}

        {/* 下行主歌名：Playfair Display 132px + 2.5px 细腻深暖棕柔边 + 电影级柔和投影 */}
        <div
          style={{
            display: "inline-flex",
            alignItems: "baseline",
            justifyContent: "center",
            whiteSpace: "nowrap",
            textAlign: "center",
            color: titleTextColor,
            lineHeight: 1.14,
            WebkitTextStroke: `2.5px ${strokeColor}`,
            paintOrder: "stroke fill",
            textShadow:
              "0 3px 9px rgba(24, 13, 5, 0.86), 0 8px 26px rgba(24, 13, 5, 0.60), 0 1px 2px rgba(24, 13, 5, 0.90), 0 0 24px rgba(255, 236, 194, 0.30)",
            opacity: titleOpacity,
            transform: `translateY(${titleTranslateY.toFixed(2)}px) scale(${titleScale.toFixed(4)})`,
          }}
        >
          {hasBookQuotes ? (
            <>
              <span
                style={{
                  fontFamily: `"${seriesFontFamily}", "Noto Serif SC", serif`,
                  fontWeight: 700,
                  fontSize: Math.round(titleFontSize * 0.84),
                  marginRight: -18,
                  opacity: 0.96,
                }}
              >
                《
              </span>
              <span
                style={{
                  fontFamily: `"${titleFontFamily}", "${seriesFontFamily}", Georgia, serif`,
                  fontWeight: 700,
                  fontSize: titleFontSize,
                  letterSpacing: "0.025em",
                }}
              >
                {innerTitle}
              </span>
              <span
                style={{
                  fontFamily: `"${seriesFontFamily}", "Noto Serif SC", serif`,
                  fontWeight: 700,
                  fontSize: Math.round(titleFontSize * 0.84),
                  marginLeft: -18,
                  opacity: 0.96,
                }}
              >
                》
              </span>
            </>
          ) : (
            <span
              style={{
                fontFamily: `"${titleFontFamily}", "${seriesFontFamily}", Georgia, serif`,
                fontWeight: 700,
                fontSize: titleFontSize,
                letterSpacing: "0.025em",
              }}
            >
              {rawTitle}
            </span>
          )}
        </div>
      </div>
    </AbsoluteFill>
  );
}
