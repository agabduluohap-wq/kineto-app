# Развёртывание Always-On сервера «Импульс» + свой TURN для App Store / Google Play

Чтобы звонки между тренерами и учениками работали **мгновенно из любой точки мира без засыпания сервера** (включая жёсткий мобильный 4G/5G CGNAT в Казахстане, СНГ, Европе и США), используйте один из двух проверенных вариантов ниже.

---

## Вариант 1 (Самый быстрый — 3 минуты): Fly.io Always-On + Metered TURN

Конфиг `server/fly.toml` уже настроен с `auto_stop_machines = "off"` и `min_machines_running = 1` (сервер **никогда не засыпает**).

```bash
cd server
fly auth login
fly launch --copy-config --no-deploy

# Опционально: подключите свои ключи Metered TURN (metered.ca) или своего coturn:
fly secrets set \
  KINETO_TURN_URLS="turn:global.relay.metered.ca:80,turn:global.relay.metered.ca:443,turns:global.relay.metered.ca:443?transport=tcp" \
  KINETO_TURN_USER="YOUR_METERED_USER" \
  KINETO_TURN_CRED="YOUR_METERED_CRED"

fly deploy
```

Проверка здоровья:
```bash
curl https://kineto-impulse-server.fly.dev/health
curl https://kineto-impulse-server.fly.dev/ice-config
```

---

## Вариант 2 (Собственный сервер + свой безлимитный coturn TURN — ~$5/мес на VPS)

Подойдёт любой VPS с Ubuntu 22.04/24.04 (Hetzner, DigitalOcean, PS.kz, Yandex Cloud).

1. Пропишите DNS A-записи домена на IP вашего VPS:
   - `impulse.kineto.kz` → `YOUR_VPS_IP`
   - `turn.kineto.kz` → `YOUR_VPS_IP`
2. Откройте порты в фаерволе: `80/tcp`, `443/tcp`, `3478/tcp+udp`, `5349/tcp`, `49152-65535/udp`.
3. На VPS выполните:

```bash
cd server
cp .env.example .env
nano .env   # впишите VPS_PUBLIC_IP и надёжный пароль KINETO_TURN_CRED
docker compose -f docker-compose.prod.yml up -d --build
```

Caddy автоматически получит SSL-сертификат Let's Encrypt и поднимет `wss://impulse.kineto.kz/ws`.

---

## Сборка релизных приложений с вашим сервером

После запуска сервера соберите релиз с флагами `--dart-define`:

### Android (Google Play `.aab`):
```powershell
flutter build appbundle --release `
  --dart-define=KINETO_SERVER_URL=wss://impulse.kineto.kz/ws `
  --dart-define=KINETO_FOUNDER_FREE=true `
  --dart-define=KINETO_PRIVACY_URL=https://kineto.kz/privacy.html `
  --dart-define=KINETO_TERMS_URL=https://kineto.kz/terms.html
```

### iOS (App Store `.ipa` на Mac или через `codemagic.yaml`):
```bash
flutter build ipa --release \
  --dart-define=KINETO_SERVER_URL=wss://impulse.kineto.kz/ws \
  --dart-define=KINETO_FOUNDER_FREE=true \
  --dart-define=KINETO_PRIVACY_URL=https://kineto.kz/privacy.html \
  --dart-define=KINETO_TERMS_URL=https://kineto.kz/terms.html
```

> Когда в версии **1.1** создадите платные подписки `kineto_pro_monthly` и `kineto_pro_yearly` в App Store Connect и Google Play Console, просто поменяйте флаг на `--dart-define=KINETO_FOUNDER_FREE=false` — реальный StoreKit / Google Play Billing включится автоматически!
