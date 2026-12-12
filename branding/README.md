# Branding

- `favicon.svg`: the "b" logo source. Its vector outline is built into the app (`Buckme/Art/LogoPath.swift`) and used everywhere the website shows the logo. The app icon (`AppIcon.png`) was rendered from it at 1024×1024.
- Optional overrides that the build picks up automatically:
  - `logo.png`: a white logo on a transparent background. It replaces the vector "b" everywhere.
  - `icon.png`: a square app icon (ideally 1024×1024). It replaces `AppIcon.png`.
