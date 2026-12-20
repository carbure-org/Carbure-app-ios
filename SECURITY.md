# Security policy

The Carbure app shows bank transactions and keeps the credentials of the server in the
iOS Keychain. Thank you for helping to keep it safe.

## Supported versions

Only the **latest version on the App Store** receives security fixes. Please update
before reporting an issue.

| Version | Supported |
|---|---|
| Latest App Store version | ✅ |
| Older versions | ❌ |

A vulnerability of the server goes to the [Carbure](https://github.com/carbure-org/Carbure/security)
repository.

## Reporting a vulnerability

**Do not open a public issue.** Report it privately through GitHub:
[**Report a vulnerability**](https://github.com/carbure-org/Carbure-app-ios/security/advisories/new)
(Security tab → *Report a vulnerability*).

Please include:

- the version of the app and of iOS, and the version of the server;
- the steps to reproduce, and a proof of concept if you have one;
- the impact you expect (data read or changed, credentials exposed…).

Never include real bank data, credentials or tokens; use the demo mode of the app or the
sample data of the server (`./start.sh`).

## What to expect

Carbure is maintained on spare time, on a best-effort basis:

- acknowledgement within **7 days**;
- a first assessment (accepted or not, severity) within **30 days**;
- for an accepted vulnerability: a fix in a new version of the app, then a GitHub security
  advisory that credits you, unless you prefer to stay anonymous.

Please keep the vulnerability private until the fix is released.
