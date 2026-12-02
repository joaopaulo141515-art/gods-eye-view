import { createStandaloneApplication } from './standalone/application.js';
import { startPageLocale } from './i18n/page.js';
import { describeError } from './app/errors.js';
import { t } from './i18n/index.js';
import { PHOTON_SETTING as photonSetting } from './search/photonSetting.js';

/**
 * A hosted copy's Cesium ion token, served by the server from its environment
 * (server/standalone/hosted-config.js) when the build carries none.
 */
async function hostedCesiumToken() {
  if (import.meta.env.CESIUM_ION_TOKEN) return import.meta.env.CESIUM_ION_TOKEN;
  try {
    const response = await fetch('/api/hosted-config', { cache: 'no-store' });
    if (!response.ok) return undefined;
    const config = await response.json();
    return typeof config?.cesiumToken === 'string' && config.cesiumToken
      ? config.cesiumToken
      : undefined;
  } catch {
    return undefined;
  }
}

// The page's language loads before any view renders: its catalog, then the
// application that renders in it.
const application = Promise.all([
  startPageLocale(document),
  hostedCesiumToken(),
]).then(([, cesiumToken]) =>
  createStandaloneApplication({
    googleApiKey: import.meta.env.GOOGLE_MAPS_API_KEY,
    cesiumToken,
    geospatial:
      photonSetting === undefined
        ? {}
        : { endpoints: { photon: photonSetting } },
    allowQaRegistration: import.meta.env.DEV,
  }),
);

application
  .then((app) => app.start())
  .catch((error) => {
    console.error("God's Eye View initialization failed:", error);
    const loaderStatus = document.querySelector(
      '#loading-screen .loader-status',
    );
    loaderStatus.textContent = t('Error: {message}', {
      message: describeError(error),
    });
    loaderStatus.style.color = '#ff4444';
  });
