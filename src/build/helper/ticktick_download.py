"""Download the exact requested TickTick release through public store pages."""
import re
import sys
from pathlib import Path

from playwright.sync_api import Error, sync_playwright

PUREAPPS = "https://ticktickto-do-list.en.pureapps.com/android/"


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


def main():
    version, output, browser_path = sys.argv[1:]
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path=browser_path, timeout=30000)
        print(f"[+] Launched installed browser {browser.version}", flush=True)
        try:
            page = browser.new_page(accept_downloads=True, locale="en-US")
            pureapps(page, version, output)
        finally:
            browser.close()
    if not Path(output).is_file():
        raise ValueError("No archive downloaded")


if __name__ == "__main__":
    try:
        main()
    except ValueError as exc:
        print(f"[-] TickTick download: {exc}", file=sys.stderr)
        sys.exit(1)
    except (Error, OSError) as exc:
        # Browser exceptions can contain temporary download URLs. Do not print them.
        print(f"[!] TickTick browser download failed: {type(exc).__name__}", file=sys.stderr)
        sys.exit(1)
