// Excel 正式版不使用舊雲端版 Service Worker。
// 此更新只移除本 App 的歷史快取，並解除自身註冊。
self.addEventListener("install", event => { event.waitUntil(self.skipWaiting()); });
self.addEventListener("activate", event => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.filter(k => k.startsWith("design-app-")).map(k => caches.delete(k)));
    await self.registration.unregister();
  })());
});
