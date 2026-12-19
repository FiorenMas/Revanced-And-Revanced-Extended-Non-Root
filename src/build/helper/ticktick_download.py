"""Download the exact requested TickTick release through public store pages."""
import re
import sys
from pathlib import Path
from urllib.parse import urljoin, urlsplit

from playwright.sync_api import Error, sync_playwright

PUREAPPS = "https://ticktickto-do-list.en.pureapps.com/android/"
UPTODOWN = "https://ticktick.en.uptodown.com/android/"


def download(page, button, output):
    with page.expect_download(timeout=90000) as event:
        button.click(timeout=15000)
    event.value.save_as(output)
    print(f"[+] Download saved ({Path(output).stat().st_size} bytes)", flush=True)


def pureapps(page, version, output):
    page.goto(PUREAPPS + "download/", wait_until="domcontentloaded", timeout=30000)
    # The current download page spells out the full release version.
    current = page.get_by_text(re.compile(r"^Version\s+" + re.escape(version) + r"(?:\s|$)"))
    if current.count() or page.get_by_text(version, exact=True).count():
        button = page.get_by_role("button", name=re.compile(r"^Download(?:\s|$)")).filter(visible=True)
    else:
        page.goto(PUREAPPS + "older-versions/", wait_until="domcontentloaded", timeout=30000)
        row = page.locator("li").filter(has_text=re.compile(r"^\s*" + re.escape(version) + r"(?:\s|$)"))
        if row.count() != 1:
            raise ValueError("Exact PureApps release not found")
        # Older releases can have an expandable version row.
        button = row.get_by_role("button", name=re.compile(r"^Download(?:\s|$)")).filter(visible=True)
        if not button.count():
            row.get_by_text(version, exact=True).click(timeout=10000)
    if button.count() != 1:
        raise ValueError("No unique PureApps download button")
    download(page, button, output)


def uptodown_pages(page, version):
    page.goto(UPTODOWN + "versions", wait_until="domcontentloaded", timeout=30000)
    # A version row links to its numeric file ID. Never use a fixed ID or latest.
    links = []
    for row in page.locator("#versions-items-list [data-url]").all():
        text = row.locator(".version")
        if text.count() == 1 and text.inner_text().strip() == version:
            links.append(urljoin(UPTODOWN, row.get_attribute("data-url")))
    if links:
        yield from links
        return
    # The site's paginated version catalog also exposes the exact release URL.
    code = page.locator("#detail-app-name").get_attribute("data-code", timeout=10000)
    if not code or not code.isdecimal():
        return
    for number in range(1, 6):
        response = page.request.get(f"{UPTODOWN}apps/{code}/versions/{number}", timeout=15000)
        if not response.ok:
            return
        payload = response.json()
        rows = (payload.get("data") or []) if isinstance(payload, dict) else []
        if not rows:
            return
        links = []
        for row in rows:
            if row.get("version") != version:
                continue
            link = row.get("versionURL")
            if isinstance(link, dict):
                link = "/".join(str(link.get(k, "")).strip("/") for k in ("url", "extraURL", "versionID"))
            if isinstance(link, str):
                links.append(urljoin(UPTODOWN, link))
        if links:
            yield from links
            return


def uptodown(page, version, output):
    urls = list(dict.fromkeys(uptodown_pages(page, version)))
    for url in urls:
        # Only follow links to the configured store's exact-version download pages.
        target = urlsplit(url)
        if (target.scheme != "https" or target.netloc != urlsplit(UPTODOWN).netloc
                or not re.fullmatch(r"/android/download/\d+(?:-x)?/?", target.path)):
            continue
        try:
            page.goto(url, wait_until="domcontentloaded", timeout=30000)
            button = page.locator("#detail-download-button")
            download(page, button, output)
            return
        except Error:
            print("[!] Uptodown download did not start", file=sys.stderr)
    raise ValueError("No downloadable exact Uptodown release found")


def main():
    source, version, output, browser_path = sys.argv[1:]
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path=browser_path, timeout=30000)
        print(f"[+] Launched installed browser {browser.version}", flush=True)
        try:
            page = browser.new_page(accept_downloads=True, locale="en-US")
            {"pureapps": pureapps, "uptodown": uptodown}[source](page, version, output)
        finally:
            browser.close()
    if not Path(output).is_file():
        raise ValueError("No archive downloaded")


if __name__ == "__main__":
    try:
        main()
    except (Error, OSError, ValueError, KeyError) as exc:
        # Browser exceptions can contain temporary download URLs. Do not print them.
        print(f"[!] TickTick browser download failed: {type(exc).__name__}", file=sys.stderr)
        sys.exit(1)
