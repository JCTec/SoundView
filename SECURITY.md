# Security Policy

SoundView is a client-side app. Import, separation, mixing and export run **on
device**, and the app sends nothing to any server of ours: no audio, telemetry or
account data. When iCloud is on, the library is stored in the user's own iCloud
Drive (synced by the system, not by SoundView); otherwise it stays on the device.
The app has no networking code of its own, so its network attack surface is
minimal by design.

## Reporting a vulnerability

Please report suspected vulnerabilities privately via GitHub's
[**Report a vulnerability**](https://github.com/JCTec/SoundView/security/advisories/new)
(Security → Advisories). Do **not** open a public issue for security reports.

Include repro steps, affected version/commit, and impact. I aim to acknowledge
within a few days. As a personal open-source project there is no formal SLA, but
valid reports will be addressed and credited if you wish.

## Scope

- ✅ In scope: the SoundView app code in this repository.
- ➖ Out of scope: third-party dependencies (report upstream), and the Demucs model
  weights themselves (Meta).
