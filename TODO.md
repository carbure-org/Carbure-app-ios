# TODO

Remaining tasks on the iOS app. A finished task is removed from this list (the Git history
keeps track of what was done).

- [ ] **Apple Developer** (bundle renamed `org.carbure.app`): create the App ID
      `org.carbure.app` (team `M5QBT9H9V7`) with the **Push Notifications** and
      **Associated Domains** capabilities, then regenerate the provisioning profiles.
- [ ] **Carbure Push** (relay `ltoinel/Carbure-push`): the APNs topic must be
      `org.carbure.app` (the former bundle identifier no longer receives the push
      notifications). Check with **Send a test notification** in the portal.
- [ ] **Universal Links**: once the site is deployed, check that
      `https://carbure.org/.well-known/apple-app-site-association` is served (JSON, HTTP 200,
      no redirect) and that a QR code with `https://carbure.org/app/?server=<API URL>`
      opens the app with the server prefilled on a real iPhone.
- [ ] **Dark mode**: the theme is saved in the profile (`PUT /user`) only once the migration
      `2026-10-19_user_theme` is applied on the server (409 before: the theme stays on the
      device).
- [ ] **Bank sync**: the interactive synchronisation (validation by code, SMS OTP) is not
      supported by the app.
- [ ] Commit the pending changes (API update, Universal Links, bundle `org.carbure.app`,
      dark mode).
