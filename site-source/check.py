#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Run python3 site-source/check.py from the repository. This check never uses the network.

Checks static markup and CSS. It does not execute JavaScript, test the browser
layout, or establish that an external destination is currently available.
"""
from html.parser import HTMLParser
from pathlib import Path
import re
import sys
from urllib.parse import unquote, urlsplit

SITE = Path(__file__).resolve().parents[1] / "site"
HOME = SITE / "index.html"
# Link inventory taken from https://codling.app/ on 2026-12-21.
SECTIONS = {"main", "features", "devices", "docs", "get"}
LANDMARKS = SECTIONS | {"inside", "packages", "ios", "open"}
GUIDES = {"undo", "safe-mode", "compatibility", "developers", "repositories",
          "migration", "performance", "accuracy", "source-warnings", "security", "reporting"}
DESTINATIONS = {
    "https://github.com/codling-app/burrow",
    "https://github.com/codling-app/burrow/blob/main/docs/accuracy.md",
    "https://github.com/codling-app/burrow/blob/main/docs/api.md",
    "https://github.com/codling-app/burrow/blob/main/docs/migrating-from-ellekit.md",
    "https://github.com/codling-app/codling",
    "https://github.com/codling-app/codling/blob/main/LICENSE",
    "https://github.com/codling-app/codling/blob/main/SECURITY.md",
    "https://github.com/codling-app/codling/blob/main/docs/piracy-sources.md",
    "https://github.com/codling-app/codling/blob/main/docs/repository-owners.md",
    "https://github.com/codling-app/codling/blob/main/docs/security-review-0.1.md",
    "https://github.com/codling-app/codling/blob/main/docs/speed-0.1.md",
    "https://nexusjb.com",
    "https://x.com/CodlingApp",
    "https://x.com/kik_kamal",
}
SCREENS = [
    SITE / "assets" / "images" / (name + suffix + ".webp")
    for name in ("featured", "queue", "system", "device-info")
    for suffix in ("", "-dark")
]


def css_refs(css):
    """Extract CSS URL resources and quoted stylesheet imports."""
    css = re.sub(r"/\*.*?\*/", "", css, flags=re.S)
    for match in re.finditer(r"""(?:url\(\s*|@import\s+(?=["']))(?:"([^"]*)"|'([^']*)'|([^\s)]+))""", css, re.I):
        value = next(v for v in match.groups() if v is not None)
        if not value.startswith(("#", "var(", "url(")):
            yield value


class Page(HTMLParser):
    def __init__(self, source):
        super().__init__()
        self.ids = set()
        self.refs = []
        self.in_style = False
        self.feed(source)
        self.close()

    def handle_starttag(self, tag, attrs):
        values = dict(attrs)
        self.in_style = tag == "style"
        if values.get("id"):
            self.ids.add(values["id"])
        if tag == "a" and values.get("name"):
            self.ids.add(values["name"])
        for key in ("href", "src", "poster", "xlink:href"):
            if values.get(key):
                self.refs.append((values[key], tag == "a" and key == "href"))
        for key in ("srcset", "imagesrcset"):
            sources = values.get(key) or ""
            # Commas in data URIs do not separate candidates.
            while sources.strip(" ,\n\t\r"):
                candidate, *rest = sources.lstrip(" ,\n\t\r").split(None, 1)
                self.refs.append((candidate.rstrip(","), False))
                sources = rest[0] if rest else ""
                if not candidate.endswith(","):
                    sources = sources.partition(",")[2]
        self.refs.extend((u, False) for u in css_refs(values.get("style") or ""))

    def handle_data(self, data):
        if self.in_style:
            self.refs.extend((u, False) for u in css_refs(data))

    def handle_endtag(self, tag):
        if tag == "style":
            self.in_style = False


def check():
    if not HOME.is_file():
        print("Missing site/index.html.", file=sys.stderr)
        return 1
    pages = {p: Page(p.read_text(encoding="utf-8")) for p in SITE.rglob("*.html")}
    refs = {p: doc.refs for p, doc in pages.items()}
    for p in SITE.rglob("*.css"):
        refs[p] = [(u, False) for u in css_refs(p.read_text(encoding="utf-8"))]

    errors = set()
    outbound = set()
    navigation = set()
    for source, entries in refs.items():
        for raw, link in entries:
            url = urlsplit(raw.strip())
            if url.scheme or url.netloc:
                if link:
                    outbound.add(url._replace(fragment="", query="").geturl().rstrip("/"))
                continue
            path = unquote(url.path)
            target = source
            if path:
                base = SITE if path.startswith("/") else source.parent
                target = (base / path.lstrip("/")).resolve()
                if target.is_dir():
                    target = target / "index.html"
            location = f"{source.relative_to(SITE)} -> {raw}"
            if SITE not in target.parents or not target.is_file():
                errors.add(f"Missing local resource: {location}")
                continue
            fragment = unquote(url.fragment).split(":~:text=", 1)[0]
            if fragment and fragment.lower() != "top" and target in pages and fragment not in pages[target].ids:
                errors.add(f"Unknown page anchor: {location}")
            if link and source == HOME and target == HOME and fragment:
                navigation.add(fragment)

    for name in GUIDES:
        target = SITE / (name + ".html")
        if target not in pages or not any(p == target.name and islink for p, islink in refs[HOME]):
            errors.add("Missing guide or homepage entry: " + name)
    for anchor in LANDMARKS - pages[HOME].ids:
        errors.add("Missing homepage section: #" + anchor)
    for anchor in SECTIONS - navigation:
        errors.add("Missing homepage link: #" + anchor)
    for url in DESTINATIONS - outbound:
        errors.add("Missing original destination: " + url)
    for image in SCREENS:
        if not image.is_file() or image.stat().st_size == 0:
            errors.add("Missing or empty screenshot: " + image.name)
    if errors:
        print("\n".join(sorted(errors)), file=sys.stderr)
        return 1
    print(f"PASS — {len(pages)} HTML pages, {len(LANDMARKS)} landmarks, {len(SECTIONS)} original anchors, "
          f"{len(DESTINATIONS)} original destinations, {len(SCREENS)} screenshots. "
          "Static local references and page anchors resolve.")
    return 0


if __name__ == "__main__":
    sys.exit(check())
