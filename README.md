# AIB Mobile false jailbreak lockout

Public incident report for a false security block in the AIB Mobile iOS app.

Related coverage: [AIB’s new app is locking out normal iPhones with a false jailbreak warning](https://goosed.ie/news/aib-rooted-iphone-issue/) (Goosed.ie, 8 September 2026).

## Why this is public

I already contacted AIB. Support did not restore access. I already submitted a formal complaint. Nothing has been sorted. The same security screen is still there.

Private channels have been exhausted. Publishing this record is the remaining way to document the lockout.

I am publishing this report, and I will keep it public, even if AIB attempts to go against me for doing so.

## Summary

AIB Mobile is blocking a stock iPhone with this message:

> Unfortunately, you can't use the AIB Mobile app as your phone doesn't meet our current security requirements. To help keep your information secure, we recommend only installing apps from trusted sources and following your device security guidance.

The phone is not jailbroken. The same screen remained after the checks AIB and public reports recommend.

This report documents one affected device. It is a customer incident record.

## Affected setup

| Item | Value |
|---|---|
| Bank | AIB |
| App | AIB Mobile |
| App version | 26.11.56 |
| Bundle ID | `ie.aib.mobilebanking` |
| Install source | Apple App Store |
| Device | iPhone 14 Pro |
| iOS | 18.7.8 |
| Date of this report | 1 January 2027 |

AIB’s App Store listing and the app itself support iOS 16.4 and later. iOS 18.7.8 is inside that supported range.

## What the customer sees

The app opens and then stops on the security-requirements screen above. The customer cannot log in, approve Internet Banking, or use the app for everyday banking.

AIB’s own FAQ maps this class of failure to a jailbroken or rooted device, and also says the same “security requirements” message can appear because of phone settings or apps installed from a source AIB does not recognise as trusted.

## Checks already done on this phone

These checks were run on the affected iPhone:

- No jailbreak tools such as Cydia, Sileo, Filza, or TrollStore
- No VPN or device-management profiles in **Settings > General > VPN & Device Management**
- Developer Mode tested off; the same AIB screen still appeared
- All development-signed / non-App Store apps were removed
- After that cleanup, the phone had only App Store signed user apps
- AIB Mobile was opened again and showed the same screen

A diagnostic app, [AIB Integrity Probe](AIBIntegrityProbe/), was built and run on the same phone to attest the public checks:

- Expo Device jailbreak checks: clean
- Official PingOne MFA SDK 2.4.2, the same version bundled in AIB Mobile: local `rooted` flag `false`
- Apple App Attest: supported, key generation and attestation succeeded in the development environment

Those public checks did not flag this iPhone as jailbroken. The probe source and the redacted on-device report are in [`AIBIntegrityProbe/`](AIBIntegrityProbe/).

## What this report does not claim

The encrypted AIB app binary was not modified, re-signed, or hooked. AIB’s server-side PingOne tenant decision and AIB’s own native `SecurityChecksModule` were not inspected from inside the production app.

The public evidence is:

1. The phone is a stock iPhone 14 Pro on a supported iOS version
2. The App Store AIB app shows the security-requirements / jailbreak lockout
3. The usual customer-side explanations were checked and did not clear it
4. Public jailbreak checks on the same phone, run by [AIB Integrity Probe](AIBIntegrityProbe/), returned clean results
5. AIB was contacted and did not restore access

## Customer impact

AIB Mobile is also used to approve Internet Banking logins. When the app is blocked, the official fallback is browser banking with a card reader or an SMS code. That fallback is a poor substitute for mobile banking on the phone the customer actually carries.

AIB support was contacted and gave generic troubleshooting answers. A formal complaint has been submitted. Nothing has been sorted.

## Official AIB pages

- [AIB mobile app FAQs](https://www.aib.ie/help-and-guidance/mobile-banking-faqs)
- [AIB PSD2 / Strong Customer Authentication](https://www.aib.ie/psd2)
- Support: 0818 724 724, or +353 1 771 2424 from outside Ireland
- [AIB complaint form](https://www.aib.ie/personal-forms/complaint-form)
- [Financial Services and Pensions Ombudsman](https://www.fspo.ie)

## Diagnostic application

The attestation app used for this report is published in this repository:

- Source: [`AIBIntegrityProbe/`](AIBIntegrityProbe/)
- On-device report: [`AIBIntegrityProbe/results/probe-report-2027-01-01.txt`](AIBIntegrityProbe/results/probe-report-2027-01-01.txt)

It reports Expo jailbreak checks, official PingOne MFA SDK 2.4.2 local results, and Apple App Attest. It does not bypass AIB’s checks, and it does not include AIB credentials or AIB’s encrypted app binary.

## GitHub reports

GitHub search on 1 January 2027 found no dedicated public issue tracker for the 2026 iPhone false-jailbreak lockout besides this report. The GitHub reports that do exist for AIB Mobile are listed below. Most of them are Android / GrapheneOS compatibility reports.

- [ppamorim/aib-mobile-false-jailbreak](https://github.com/ppamorim/aib-mobile-false-jailbreak) — this iPhone 14 Pro incident report
- [PrivSec-dev/banking-apps-compat-report#202 — AIB Mobile](https://github.com/PrivSec-dev/banking-apps-compat-report/issues/202) — Ireland Android compatibility thread; later comments record 2FA / security-update failures, and a July 2026 comment says the remaining paths were AIB web banking with a card reader or a stock-firmware device
- [PrivSec-dev/banking-apps-compat-report#549 — AIB Ireland](https://github.com/PrivSec-dev/banking-apps-compat-report/issues/549) — December 2024 report that AIB Mobile would not install from the Play Store on a Pixel 4a; closed as a duplicate of #202
- [PrivSec-dev/banking-apps-compat-report#787 — AIB 2FA Issue](https://github.com/PrivSec-dev/banking-apps-compat-report/issues/787) — November 2025 report of repeated “Authentication Failed” on Pixel 7 after AIB’s 2FA change
- [PrivSec-dev/banking-apps-compat-report#1036 — AIB Mobile](https://github.com/PrivSec-dev/banking-apps-compat-report/issues/1036) — July 2026 report that AIB Mobile 26.6.28 returned “Your device isn't compatible with this version” on Pixel 9 and Pixel 10; closed as a duplicate of #202
- [PrivSec-dev/banking-apps-compat-report#734 — AIB (NI) Mobile](https://github.com/PrivSec-dev/banking-apps-compat-report/issues/734) — August 2025 Northern Ireland Android report that the app stopped working when Play Integrity failed
- [PrivSec-dev/privsec.dev — Banking applications compatibility with GrapheneOS](https://github.com/PrivSec-dev/privsec.dev/blob/main/content/posts/android/Banking%20Applications%20compatibility%20with%20GrapheneOS.md) — lists AIB Mobile and AIB (NI) Mobile as incompatible, linking to #202 and #734

## Other public reports

### News

- [Goosed.ie: AIB’s new app is locking out normal iPhones with a false jailbreak warning](https://goosed.ie/news/aib-rooted-iphone-issue/) (8 September 2026)
- [Goosed.ie: AIB’s new app experience has brought some issues](https://goosed.ie/news/aibs-new-app-experience-has-brought-some-issue/) (25 September 2026)

### Reddit

- [r/ireland: The new AIB iOS app thinks my phone is jailbroken](https://www.reddit.com/r/ireland/comments/1vx6frq/the_new_aib_ios_app_thinks_my_phone_is_jailbroken/) (24 August 2026)
- [r/AskIreland: AIB app thinks my iPhone is jailbroken?](https://www.reddit.com/r/AskIreland/comments/1vx7qtz/aib_app_thinks_my_iphone_is_jailbroken/) (24 August 2026)
- [r/AskIreland: Anyone with AIB been able to resolve the issue with new app thinking phone is jailbroken?](https://www.reddit.com/r/AskIreland/comments/1w7xf0f/anyone_with_aib_been_able_to_resolve_the_issue/) (5 September 2026)
- [r/irishpersonalfinance: AIB app feedback](https://www.reddit.com/r/irishpersonalfinance/comments/1wg1vu2/aib_app_feedback/) (14 September 2026; comments include a false-jailbreak lockout and a GrapheneOS lockout)
- [r/AskIreland: AIB App Update?](https://www.reddit.com/r/AskIreland/comments/1wwyfod/aib_app_update/) (3 October 2026)
- [r/AskIreland: Anyone else getting this error?](https://www.reddit.com/r/AskIreland/comments/1xjoma4/anyone_else_getting_this_error/) (30 October 2026)

### Forums

- [GrapheneOS: AIB mobile banking app — “Your device isn't compatible with this version”](https://discuss.grapheneos.org/d/37248-aib-mobile-banking-app-your-device-isnt-compatible-with-this-version) (June 2026)
- [boards.ie: New banking access setup from today: AIB](https://www.boards.ie/discussion/2058015138/new-banking-access-setup-from-today-aib) (2019 reports of false rooted detection)

If you are seeing the same screen on a non-jailbroken iPhone, keep a note of the app version, iOS version, device model, and the exact on-screen text. That record is useful for an AIB complaint.
