// Добавляет разрешения (геолокация, камера, фото) в нативные проекты Android и iOS.
// Запускать после `npx cap add android` / `npx cap add ios`. Повторный запуск безопасен.
const fs = require('fs');
const path = require('path');
const root = path.join(__dirname, '..');

const manifest = path.join(root, 'android', 'app', 'src', 'main', 'AndroidManifest.xml');
if (fs.existsSync(manifest)) {
  let x = fs.readFileSync(manifest, 'utf8');
  const add = [
    '<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />',
    '<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />',
    '<uses-permission android:name="android.permission.CAMERA" />',
    '<uses-feature android:name="android.hardware.location.gps" android:required="false" />',
    '<uses-feature android:name="android.hardware.camera" android:required="false" />',
  ].filter(l => !x.includes(l));
  if (add.length) {
    x = x.replace('</manifest>', '    ' + add.join('\n    ') + '\n</manifest>');
    fs.writeFileSync(manifest, x);
  }
  console.log('Android: разрешения добавлены');
} else console.log('Android-проект не найден (выполните npx cap add android)');

const plist = path.join(root, 'ios', 'App', 'App', 'Info.plist');
if (fs.existsSync(plist)) {
  let x = fs.readFileSync(plist, 'utf8');
  const keys = {
    NSLocationWhenInUseUsageDescription: 'UrbanHeatAI определяет место съёмки, чтобы подобрать растения под почву и климат.',
    NSCameraUsageDescription: 'Камера нужна, чтобы сфотографировать участок для ИИ-сканирования и отчётов о посадке.',
    NSPhotoLibraryUsageDescription: 'Доступ к фото нужен, чтобы выбрать снимок участка или посадки.',
  };
  const ins = Object.entries(keys).filter(([k]) => !x.includes('<key>' + k + '</key>'))
    .map(([k, v]) => `\t<key>${k}</key>\n\t<string>${v}</string>`).join('\n');
  if (ins) {
    const i = x.lastIndexOf('</dict>');
    x = x.slice(0, i) + ins + '\n' + x.slice(i);
    fs.writeFileSync(plist, x);
  }
  console.log('iOS: описания разрешений добавлены');
} else console.log('iOS-проект не найден (выполните npx cap add ios на Mac)');
