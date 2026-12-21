# Codling's website

The website lives in [`site/`](../site): one page of plain HTML and CSS, with
no scripts, cookies, fonts or images from anywhere else. The
[Website workflow](../.github/workflows/pages.yml) publishes it to GitHub
Pages whenever `site/` changes on `main`.

## Address

The site is at <https://codling.app>. The domain's DNS has four `A` records
for `codling.app` pointing at GitHub Pages (185.199.108.153,
185.199.109.153, 185.199.110.153 and 185.199.111.153) and a `CNAME` record
for `www` pointing at `codling-app.github.io`, none of them proxied, so
GitHub can issue the HTTPS certificate. A `TXT` record named `_github-pages-
challenge-codling-app` verifies the domain for the codling-app organization;
it has to stay, or the domain stops being verified.

The custom domain is set under Settings, Pages, with HTTPS enforced. The
site is published by a workflow, so it needs no `CNAME` file.

## Before the public release

The site is not announced yet. Until then:

- `site/index.html` carries `<meta name="robots" content="noindex, nofollow">`,
  so search engines leave it out of their results.
- Nothing links to it but Codling's own Featured tab: not the README, not
  the package's `Homepage` field in `scripts/package-deb.sh`, and not the
  Nexus website.
- "Get Codling" says that Codling is not released yet, with no download
  button.

## Launch checklist

1. Remove the `robots` meta tag from `site/index.html`.
2. Replace the "Get Codling" text with how to install Codling.
3. Point `Homepage` in `scripts/package-deb.sh` and the README at the site.

## Rules for the site

- Every feature on the page works on a real device today. Planned features
  are not listed.
- Screenshots are real screenshots of Codling, not drawings of it.
- The colors match `App/Palette.swift`, in Light and Dark.
- No third-party requests and no tracking, as in the app.
