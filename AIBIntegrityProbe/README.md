# AIB Integrity Probe

Diagnostic iOS app used for this incident report. It runs public checks that match libraries found in AIB Mobile 26.11.56 and reports each result. It does not patch, hide, or bypass those checks.

This is the application that was installed on the affected iPhone 14 Pro and used to attest the public integrity checks.

## What this can replicate

- Expo Device `isRootedExperimentalAsync` checks, itemized
- Official PingOne MFA SDK 2.4.2 `configure`, `getInfo`, `generateMobilePayload`
- Apple App Attest availability, key generation, and attestation
- Local environment signals: debugger, proxy, VPN interfaces, Developer Mode sysctl

## What this cannot replicate

- AIB custom `SecurityChecksModule` native code from the encrypted IPA
- PingOne pairing / server-side `DEVICE_INTEGRITY_FAILED` without AIB's PingOne tenant
- Daon Trust SDK device integrity without a TrustX server URL and Fingerprint API key

## Build

Ping Identity's SDK license does not allow this repository to redistribute `PingOneSDK.xcframework`. Fetch the official 2.4.2 binary first:

```sh
./fetch-pingone.sh
```

Then open `AIBIntegrityProbe.xcodeproj`, select your development team, and run on a physical iPhone.

Official SDK source: [pingidentity/pingone-mobile-sdk-ios](https://github.com/pingidentity/pingone-mobile-sdk-ios)

## Results from the affected phone

See [results/probe-report-2027-01-01.txt](results/probe-report-2027-01-01.txt).
