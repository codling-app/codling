# Codling's website

The website lives in [`site/`](../site): a home page and eleven short guides
in plain HTML and CSS, three small scripts of its own, and the Inter typeface,
served from the site itself. Nothing is loaded from anywhere else. The
[Website workflow](../.github/workflows/pages.yml) publishes `site/` to
GitHub Pages whenever it changes on `main`.

## Address

The site is at <https://codling.app>. The domain's DNS has four `A` records
for `codling.app` pointing at GitHub Pages (185.199.108.153,
185.199.109.153, 185.199.110.153 and 185.199.111.153) and a `CNAME` record
for `www` pointing at `codling-app.github.io`, none of them proxied, so
GitHub can issue the HTTPS certificate. A `TXT` record named
`_github-pages-challenge-codling-app` verifies the domain for the
codling-app organization; it has to stay, or the domain stops being
verified.

The custom domain is set under Settings, Pages, with HTTPS enforced. The
site is published by a workflow, so it needs no `CNAME` file.

## How it is made

The twelve HTML pages are generated, and the generated pages are committed:

| To change | Edit |
| --- | --- |
| The header, footer, home page and the layout of the guides | `site-source/build.mjs` |
| The text of the guides | `site-source/guides.mjs` |
| The Inside Codling gallery | `site-source/gallery.html` |
| Colors, glass, layout | `site/style.css`, `site/gallery.css` |
| Appearance switch, menu, choices, copying the command | `site/theme.js`, `site/site.js` |
| Gallery tabs, swiping and the enlarged screenshot | `site/gallery.js` |

After editing `site-source/`, rebuild and check, from the repository:

```sh
node site-source/build.mjs
python3 site-source/check.py
```

The Checks workflow rebuilds the pages and fails if they differ from what
is committed, then runs the check, which resolves every local link, anchor,
image and font, and confirms the guides, sections and screenshots are there.

The artwork (the box, the feature icons and the glows) is cut by CSS from
`site/assets/art/day.png` and `night.png`, the design's reference sheets.
Replacing either sheet means keeping its layout, or moving the cut-outs in
`style.css` with it.

### Scripts

`theme.js` applies the saved appearance before the page is drawn; the
choice is kept in the browser's local storage, never sent. `site.js` runs
the pull cord that switches between light and dark, the menu on narrow
screens, the Rootless and RootHide choice, and the copy button of the
verification command. `gallery.js` runs the Inside Codling tabs, swiping
and the enlarged screenshot. None of them makes a network request.

Each page sets a Content Security Policy that allows only the site's own
scripts, styles, images and font.

## Screenshots

The gallery shows four screens of the app, each in light and dark, as
600 × 1300 WebP files in `site/assets/images/` (`featured`, `queue`,
`system` and `device-info`, with `-dark` for the dark ones). They are real
screenshots of Codling, taken on a device, and the caption under the gallery
names the version and device they come from.

The developer card under Get Codling shows `kik-kamal.webp`, the picture
the developer uses on X, which he gave for the site. It is a 480 × 480
crop with the photo's metadata removed, and it is kept in the site like
everything else, so visitors never load anything from X.

## Before the public release

The site is not announced yet. Until then:

- Each page carries `<meta name="robots" content="noindex,nofollow">`, so
  search engines leave it out of their results.
- Nothing links to it but Codling's own Featured tab: not the README, not
  the package's `Homepage` field in `scripts/package-deb.sh`, and not the
  Nexus website.
- "Get Codling" leads to the release status and the projects on GitHub,
  with no download button.

## Launch checklist

1. Remove the `robots` meta tag from `site-source/build.mjs` and rebuild.
2. Replace the "Get Codling" section with how to install Codling.
3. Point `Homepage` in `scripts/package-deb.sh` and the README at the site.

## Rules for the site

- Every feature on the page works on a real device today. Planned features
  are not listed.
- Screenshots are real screenshots of Codling, not drawings of it.
- The design is the owner's. Changes to it come from him.
- No third-party requests and no tracking, as in the app.
