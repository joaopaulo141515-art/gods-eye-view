/**
 * Browser keys for a hosted copy, read from the server's environment when
 * the page opens instead of being baked into a (public) build.
 *
 * Only the Cesium ion token is offered: it is a browser-side credential by
 * design (restrict it to your site's URL in the ion dashboard). Nothing is
 * returned when CESIUM_ION_TOKEN is unset, and a build that already carries
 * a token never asks.
 */
export function hostedConfigPlugin(env = process.env) {
  const install = (server) => {
    server.middlewares.use((req, res, next) => {
      const pathname = String(req.url || '').split('?')[0];
      if (
        (req.method !== 'GET' && req.method !== 'HEAD') ||
        pathname !== '/api/hosted-config'
      ) {
        next();
        return;
      }
      const cesiumToken = String(env.CESIUM_ION_TOKEN || '').trim();
      res.writeHead(200, {
        'Content-Type': 'application/json; charset=utf-8',
        'Cache-Control': 'no-store',
      });
      res.end(JSON.stringify(cesiumToken ? { cesiumToken } : {}));
    });
  };
  return {
    name: 'hosted-config',
    configureServer: install,
    configurePreviewServer: install,
  };
}
