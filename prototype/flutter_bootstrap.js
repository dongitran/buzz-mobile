{{flutter_js}}
{{flutter_build_config}}

// The app is for phones: on a large screen it runs in a phone-sized frame. ?layout=tablet shows the tablet layout.
const framed =
  matchMedia('(min-width: 600px) and (min-height: 600px)').matches &&
  new URLSearchParams(location.search).get('layout') !== 'tablet';
document.documentElement.classList.toggle('framed', framed);

_flutter.loader.load({
  onEntrypointLoaded: async (engineInitializer) => {
    const hostElement = document.getElementById('app');
    const engine = await engineInitializer.initializeEngine(framed ? { hostElement } : {});
    await engine.runApp();
  },
});
