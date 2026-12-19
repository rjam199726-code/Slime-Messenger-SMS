# Slime Messenger

A unified messaging client, beginning with a native Android SMS/MMS foundation and a shared conversation interface.

## Project status
This repository contains the first application foundation. The initial milestone is Android SMS: request the default SMS role, read SMS conversations, open a conversation, and send SMS. MMS, contacts, notification-based integrations, and approved third-party service adapters are subsequent milestones.

**Important integration limits:** third-party apps cannot freely read or send messages in personal WhatsApp, LINE, Signal, or Telegram accounts. Slime Messenger will only use supported APIs and Android notification/reply capabilities where available; notification access is not equivalent to full account synchronization.

## Build
Requires Flutter stable and Android SDK. From the repository root:

```sh
flutter pub get
flutter run
```

The GitHub Actions workflow builds a release APK on pushes to `main` and manual dispatch.

## Privacy
SMS content is sensitive. The app requests SMS permissions only as part of its Android default-SMS experience. Do not use real private message data in issue reports.
