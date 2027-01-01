# AIB Mobile false jailbreak lockout

Public incident report for a false security block in the AIB Mobile iOS app.

Related coverage: [AIB’s new app is locking out normal iPhones with a false jailbreak warning](https://goosed.ie/news/aib-rooted-iphone-issue/) (Goosed.ie, 8 September 2026).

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

A diagnostic app using public libraries also ran on the same phone:

- Expo Device jailbreak checks: clean
- Official PingOne MFA SDK 2.4.2, the same version bundled in AIB Mobile: local `rooted` flag `false`
- Apple App Attest: supported, key generation and attestation succeeded in the development environment

Those public checks did not flag this iPhone as jailbroken.

## What this report does not claim

The encrypted AIB app binary was not modified, re-signed, or hooked. AIB’s server-side PingOne tenant decision and AIB’s own native `SecurityChecksModule` were not inspected from inside the production app.

The public evidence is:

1. The phone is a stock iPhone 14 Pro on a supported iOS version
2. The App Store AIB app shows the security-requirements / jailbreak lockout
3. The usual customer-side explanations were checked and did not clear it
4. Public jailbreak checks on the same phone returned clean results

## Customer impact

AIB Mobile is also used to approve Internet Banking logins. When the app is blocked, the official fallback is browser banking with a card reader or an SMS code. That fallback is a poor substitute for mobile banking on the phone the customer actually carries.

AIB support was contacted and gave generic troubleshooting answers. A formal complaint has been submitted.

## Official AIB pages

- [AIB mobile app FAQs](https://www.aib.ie/help-and-guidance/mobile-banking-faqs)
- [AIB PSD2 / Strong Customer Authentication](https://www.aib.ie/psd2)
- Support: 0818 724 724, or +353 1 771 2424 from outside Ireland
- [AIB complaint form](https://www.aib.ie/personal-forms/complaint-form)
- [Financial Services and Pensions Ombudsman](https://www.fspo.ie)

## Other public reports

- [Goosed.ie: AIB’s new app is locking out normal iPhones with a false jailbreak warning](https://goosed.ie/news/aib-rooted-iphone-issue/)
- [Goosed.ie: AIB’s new app experience has brought some issues](https://goosed.ie/news/aibs-new-app-experience-has-brought-some-issue/)

If you are seeing the same screen on a non-jailbroken iPhone, keep a note of the app version, iOS version, device model, and the exact on-screen text. That record is useful for an AIB complaint.
