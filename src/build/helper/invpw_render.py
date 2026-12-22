#!/usr/bin/env python3
"""Render one URL through the invisible-playwright WebSocket server."""
import json
import random
import sys
import time

from playwright.sync_api import sync_playwright

CHALLENGE_TITLES = ("just a moment...", "ddos-guard")
CHALLENGE_SELECTORS = (
    "#cf-challenge-running", ".ray_id", ".attack-box", "#cf-please-wait",
    "#challenge-spinner", "#trk_jschal_js", "#turnstile-wrapper", ".lds-ring",
)
VERIFY_BUTTON_XPATH = "//input[@type='button' and @value='Verify you are human']"
CHALLENGE_ATTEMPTS = 3
CHALLENGE_WAIT_SECONDS = 45


def _is_challenging(page):
    try:
        title = (page.title() or "").strip().lower()
        if title in CHALLENGE_TITLES:
            return True
        for selector in CHALLENGE_SELECTORS:
            if page.locator(selector).count() > 0:
                return True
    except Exception:
        return True
    return False


def _turnstile_frame(page):
    for frame in page.frames:
        try:
            url = frame.url or ""
            if "challenges.cloudflare.com" in url or "turnstile" in url:
                if frame.locator("input[type='checkbox'], label[for^='cf-chl-widget'], input[name='cf-turnstile-response']").count() > 0:
                    return frame
        except Exception:
            continue
    return None


def _click_verify(page):
    try:
        page.keyboard.press("Tab")
        time.sleep(0.12 + random.uniform(0.02, 0.1))
        page.keyboard.press("Space")
    except Exception:
        pass
    for frame in page.frames:
        try:
            button = frame.locator(f"xpath={VERIFY_BUTTON_XPATH}")
            if button.count() > 0:
                box = button.first.bounding_box()
                if box:
                    page.mouse.move(box["x"] + 5, box["y"] + 7)
                    page.mouse.click(box["x"] + 5, box["y"] + 7)
                else:
                    button.first.click(force=True)
        except Exception:
            pass
    frame = _turnstile_frame(page)
    if frame is None:
        return
    for selector in ("label[for^='cf-chl-widget']", "input[type='checkbox']"):
        try:
            element = frame.locator(selector)
            if element.count() == 0:
                continue
            box = element.first.bounding_box()
            iframe_box = None
            try:
                iframe_el = frame.frame_element()
                iframe_box = iframe_el.bounding_box()
            except Exception:
                pass
            if box and iframe_box:
                x = iframe_box["x"] + box["x"] + box["width"] / 2
                y = iframe_box["y"] + box["y"] + box["height"] / 2
                page.mouse.move(x, y)
                page.mouse.click(x, y)
            else:
                element.first.click(force=True)
            return
        except Exception:
            continue


def _solve_challenge(page):
    for attempt in range(CHALLENGE_ATTEMPTS):
        deadline = time.time() + CHALLENGE_WAIT_SECONDS
        clicked = False
        while time.time() < deadline:
            if not _is_challenging(page):
                return True
            if not clicked and _turnstile_frame(page) is not None:
                try:
                    _click_verify(page)
                    clicked = True
                except Exception:
                    pass
            time.sleep(2)
        if attempt + 1 < CHALLENGE_ATTEMPTS:
            try:
                page.reload(wait_until="domcontentloaded", timeout=120000)
            except Exception:
                pass
    return not _is_challenging(page)


def main() -> int:
    if len(sys.argv) < 3:
        return 2
    endpoint, url = sys.argv[1], sys.argv[2]
    proxy = sys.argv[3] if len(sys.argv) > 3 and sys.argv[3] else None

    with sync_playwright() as playwright:
        browser = playwright.firefox.connect(endpoint)
        context = None
        page = None
        try:
            options = {}
            if proxy:
                options["proxy"] = {"server": proxy}
            context = browser.new_context(**options)
            cookie_in = sys.argv[4] if len(sys.argv) > 4 else ""
            if cookie_in:
                try:
                    parsed = []
                    host = ""
                    from urllib.parse import urlsplit
                    host = urlsplit(url).hostname or ""
                    for pair in cookie_in.split(";"):
                        if "=" not in pair:
                            continue
                        name, value = pair.split("=", 1)
                        name = name.strip()
                        if not name:
                            continue
                        parsed.append({
                            "name": name,
                            "value": value.strip(),
                            "domain": host,
                            "path": "/",
                        })
                    if parsed:
                        context.add_cookies(parsed)
                except Exception:
                    pass
            page = context.new_page()
            response = page.goto(url, wait_until="domcontentloaded", timeout=120000)
            if _is_challenging(page):
                _solve_challenge(page)
                try:
                    response = page.reload(wait_until="domcontentloaded", timeout=120000) or response
                except Exception:
                    pass
            try:
                cookies = context.cookies(url)
                cookie_header = "; ".join(
                    f"{cookie.get('name')}={cookie.get('value')}"
                    for cookie in cookies
                    if cookie.get("name")
                )
            except Exception:
                cookie_header = ""
            user_agent = page.evaluate("navigator.userAgent")
            status = response.status if response is not None else 0
            title = page.title()
            print(json.dumps({
                "html": page.content(),
                "cookies": cookie_header,
                "user_agent": user_agent,
                "status": status,
                "title": title,
            }, ensure_ascii=False))
            return 0
        finally:
            if page is not None:
                try:
                    page.close()
                except Exception:
                    pass
            if context is not None:
                try:
                    context.close()
                except Exception:
                    pass


if __name__ == "__main__":
    raise SystemExit(main())