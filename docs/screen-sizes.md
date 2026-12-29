# Screen sizes

Codling runs on every iPhone and iPad it can be installed on: an A12 chip or
newer (the package refuses older ones), from the 4.7-inch iPhone SE to the
13-inch iPad Pro, upright and on its side, on an iPad in Split View, Slide
Over and Stage Manager windows, and on the iPhone Duo closed and open.

## How the layout adapts

Codling lays pages out by the size of its window, never the screen's: on an
iPad the window can be a third of the screen.

- **Filling the window.** On an iPad, and on an iPhone in a window at least
  600 points both wide and tall, which is the iPhone Duo open, upright or on
  its side, pages, sheets and their cards fill the window, with only their
  margins at the sides (`PageLayout` in `App/AppChrome.swift`, from the
  window's size that `WindowShape` keeps). Package lists there lay their
  rows side by side, as many across as fit at least 300 points wide each.
- **A column in the middle.** Elsewhere, every page keeps its cards and rows
  in a column at most 760 points wide, padding included, a package's page at
  most 592 and a tool's cards, such as the queue's, at most 380. On an
  iPhone held upright, or the iPhone Duo closed, the column is the window.
  On an iPhone on its side, which is wide but at most 440 points tall, the
  column stays in the middle instead of stretching across the window.
- **Sources in two columns.** In a regular-width window at least 700 points
  wide, as on an iPad, an iPhone Pro Max on its side or the iPhone Duo open
  on its side, Sources shows the list of sources beside the page of the
  source chosen, All Packages to begin with, as Sileo does on an iPad. Both
  columns stay on screen, upright too. The iPhone Duo open upright, 669
  points wide, shows one column, where two would cut the sources' names.
- **Titles.** Over a centered column, in a regular-width window, Installed
  shows its title in the middle of the navigation bar instead of as a large
  title at the left edge. On an iPad with iOS 26 it keeps the large title,
  since the tab bar takes the middle of the bar there. Featured's welcome
  card is its title, with none in the bar, except in a regular-width window
  on an iPhone, as on the iPhone Duo open, where the bar shows "Featured":
  with no title there, the iPhone Duo open upright drew the card under the
  bar's buttons and the clock.
- **Sizes from the column.** Featured's banners, a source's banners and a
  depiction's screenshots are sized from the column's measured width.
  Featured shows two banners across on an iPhone and more where each can be
  250 points wide.
- **The tab bar.** Before iOS 26, Codling draws its own floating tab bar. It
  is at most 520 points wide, with the queue bar above it the same, and 50
  points high instead of 64 when the window is short, as on an iPhone on its
  side. On iOS 26 the system's tab bar takes its place: at the bottom on an
  iPhone, at the top on an iPad.

## Checking the layout

Nobody on the team has every device, so the [Layout screenshots
workflow](../.github/workflows/screenshots.yml) takes screenshots of the main
pages on simulators: Featured, Sources, All Packages, a package, Installed and
Search, upright and on their side. It publishes them as the
`layout-screenshots` prerelease, which each run replaces.

The simulators run the app on real sources from the internet:
`ScreenshotTests/root` is laid out like a rootless jailbreak's root, with
four sources in `etc/apt` and a short dpkg status file, and simulator
builds read the jailbreak root from `CODLING_SIMULATOR_ROOT`. Builds for
devices do not have this. To take them on a Mac with Xcode 26, XcodeGen and
gpgv:

```sh
xcodegen generate
scripts/layout-screenshots.sh build products
scripts/layout-screenshots.sh shoot products 18 "iPad Pro 13-inch (M4)" screenshots
```

The workflow's simulators: iPhone SE (3rd generation), iPhone 12 mini,
iPhone 11 Pro Max (the size of the iPhone XS Max), iPhone 16 Pro Max, iPad
mini (6th generation), iPad (10th generation) and iPad Pro 13-inch (M4) on
iOS 18, which draw Codling's own tab bar, and iPhone 17 Pro Max and iPad Pro
13-inch (M5) on iOS 26.

| Date | What was checked | Result |
| --- | --- | --- |
| 2026-11-21 | All nine simulators, before the changes above | On iPads every page stretched across the window and the tab bar ran from edge to edge; on an iPhone on its side the tab bar took a third of the height |
| 2026-11-21 | All nine simulators, after them | Pages in a centered column on iPads, the tab bar at most 520 points wide and 50 high on an iPhone on its side; iPhones held upright unchanged |
| 2026-11-21 | Sources in two columns: iPad mini and iPad (10th generation) upright, iPad Pro 13-inch on its side (iOS 18 and 26), iPhone 17 Pro Max on its side | The sources beside All Packages, and a package opened beside them, upright too |

## Checking on a device with no jailbreak

Some screens have no simulator, or need a real device to judge, such as the
iPhone Duo closed and open. The [Preview build
workflow](../.github/workflows/preview.yml), started by hand and on pull
requests that change the preview build, makes **Codling Preview**
(`com.nexusjb.codling.preview`): the same app, built with Xcode 27 for
running in the app sandbox. It checks that the SDK is iOS 27.1 or later,
since the iPhone Duo lets an app fill both screens only then. Each build
carries the run's number as its build number, which Device Info shows as
Codling 0.1.0 (N) and the IPA's name as `Codling-Preview-N.ipa`. The IPA is
kept for 7 days as the run's artifact, not zipped, and the newest one also in
the draft release `codling-preview`, which only the repository's
maintainers see. It is never published as a release or a package.

- `Preview/root` stands in for /var/jb: the four sources of the layout
  screenshots and their short dpkg status file. Codling Preview reads the
  sources from the internet. The sandbox cannot start gpgv, so they say
  `Trusted: yes` and show as trusted without a signature.
- It has no root helper and installs nothing: anything that needs root ends
  with the helper's error, and the essentials are never offered.
- The IPA is not signed. Sign it with your own developer account, with the
  tool you use for that, and install it on your device. Signing keys never go
  into the repository or the workflow.
