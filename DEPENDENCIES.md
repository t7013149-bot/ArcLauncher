# Dependencies

| Component | Source | Version | Purpose | License |
| --- | --- | --- | --- | --- |
| Theos (rootless) | https://github.com/theos/theos | HEAD at build time, commit printed in workflow log | build system, `rootless.h` | GPL-3.0 |
| Theos (roothide) | https://github.com/roothide/theos | HEAD at build time, commit printed in workflow log | build system, `roothide.h` / `jbroot()` | GPL-3.0 |
| iOS SDK | https://github.com/theos/sdks (`iPhoneOS16.5.sdk`) | commit printed in workflow log | headers, private framework stubs (Preferences) | Apple SDK terms |
| MobileSubstrate API (runtime: ElleKit) | https://github.com/tealbathingsuit/ellekit | provided by the jailbreak | Logos hooks | see upstream |
| PreferenceLoader | https://github.com/roothide/preferenceloader | provided by the jailbreak repo | settings pane | see upstream |

No third-party binaries are vendored. Pin Theos/SDK commits once a build is verified on device.
