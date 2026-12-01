/**
 * Phone "lite" mode: lighter rendering for touch-first, small screens.
 * On by default on phones; `?lite=1` forces it on anywhere, `?lite=0` off.
 */

/** Frames a second drawn in lite mode until the user sets their own. */
export const LITE_FRAME_RATE = 30;
/** Share of the browser's recommended resolution drawn in lite mode. */
export const LITE_RESOLUTION_SCALE = 0.75;
/** Globe tile screen-space error in lite mode (Cesium's default is 2). */
export const LITE_GLOBE_SSE = 4;
/** City (photorealistic 3D) tile screen-space error in lite mode; Cesium's default is 16. */
export const LITE_PHOTOREAL_SSE = 24;

let cached;

export function liteModeEnabled() {
  if (cached !== undefined) return cached;
  cached = false;
  try {
    const param = new URLSearchParams(globalThis.location?.search || '').get(
      'lite',
    );
    if (param === '1' || param === 'true') return (cached = true);
    if (param === '0' || param === 'false') return (cached = false);
    const coarse = globalThis.matchMedia?.('(pointer: coarse)').matches;
    const small =
      Math.min(globalThis.screen?.width || 0, globalThis.screen?.height || 0) <=
      900;
    cached = Boolean(coarse && small);
  } catch {
    cached = false;
  }
  return cached;
}
