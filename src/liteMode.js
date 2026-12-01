/**
 * Phone "lite" mode: lighter rendering for touch-first devices, including a
 * phone browser asking for the desktop site (it still has no fine pointer).
 * `?lite=1` forces it on anywhere, `?lite=0` off.
 *
 * Each time the phone's GPU drops the globe (WebGL context lost) in lite
 * mode, the next load draws fewer pixels and coarser tiles, down to a floor.
 */

/** Frames a second drawn in lite mode until the user sets their own. */
export const LITE_FRAME_RATE = 30;
/** Share of the browser's recommended resolution, by crash level. */
const RESOLUTION_BY_LEVEL = [0.75, 0.6, 0.5];
/** Globe tile screen-space error by crash level (Cesium's default is 2). */
const GLOBE_SSE_BY_LEVEL = [4, 6, 8];
/** City (photorealistic 3D) tile screen-space error by crash level (Cesium's default is 16). */
const PHOTOREAL_SSE_BY_LEVEL = [24, 32, 40];

const CRASH_KEY = 'godsEyeView.liteContextLosses';
const MAX_LEVEL = RESOLUTION_BY_LEVEL.length - 1;

let cached;

function media(query) {
  try {
    return globalThis.matchMedia?.(query).matches === true;
  } catch {
    return false;
  }
}

export function liteModeEnabled() {
  if (cached !== undefined) return cached;
  cached = false;
  try {
    const param = new URLSearchParams(globalThis.location?.search || '').get(
      'lite',
    );
    if (param === '1' || param === 'true') return (cached = true);
    if (param === '0' || param === 'false') return (cached = false);
    const touchOnly =
      media('(pointer: coarse)') && !media('(any-pointer: fine)');
    cached = Boolean(touchOnly);
  } catch {
    cached = false;
  }
  return cached;
}

/** How many times the GPU dropped the globe in lite mode, capped. */
export function liteLevel() {
  try {
    const n = Number(globalThis.localStorage?.getItem(CRASH_KEY)) || 0;
    return Math.max(0, Math.min(MAX_LEVEL, Math.floor(n)));
  } catch {
    return 0;
  }
}

/** Remember a lost GPU context so the next load is lighter. */
export function recordLiteContextLoss() {
  try {
    const next = Math.min(MAX_LEVEL, liteLevel() + 1);
    globalThis.localStorage?.setItem(CRASH_KEY, String(next));
  } catch {
    /* storage unavailable: stay at this level */
  }
}

export const liteResolutionScale = () => RESOLUTION_BY_LEVEL[liteLevel()];
export const liteGlobeSse = () => GLOBE_SSE_BY_LEVEL[liteLevel()];
export const litePhotorealSse = () => PHOTOREAL_SSE_BY_LEVEL[liteLevel()];
