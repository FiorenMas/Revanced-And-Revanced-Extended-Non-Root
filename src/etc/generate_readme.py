import argparse
from base64 import b64encode
from collections import Counter
import hashlib
from html import escape, unescape
import json
import re
from pathlib import Path
from urllib.parse import quote


# Keep these apps at the top of both the index and download catalog.
POPULAR_APPS = ('YouTube', 'YouTube Music', 'Facebook', 'Instagram', 'Threads')

# App badges from the compact jump index in PR #189 and its follow-ups.
# Use named Simple Icons logos where available and self-contained pictograms
# elsewhere. See https://shields.io/docs/logos for custom logo support.
def icon_badge(label, path, color='475569'):
    svg = (
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">'
        f'<path d="{path}" fill="none" stroke="white" stroke-width="2" '
        'stroke-linecap="round" stroke-linejoin="round"/></svg>'
    )
    logo = quote('data:image/svg+xml;base64,' + b64encode(svg.encode()).decode(), safe='')
    label = quote(label.replace('-', '--').replace('_', '__'), safe='')
    return f'{label}-{color}?style=flat-square&logo={logo}'


APP_ICON = 'M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z'


APP_BADGES = {
    'android-auto': icon_badge('Android Auto', 'M3 16l2-7h14l2 7M5 16h14M7 16v3M17 16v3M7 12h10', '34A853'),
    'adobe-acrobat': icon_badge('Adobe Acrobat', 'M6 3h8l4 4v14H6zM14 3v5h4M9 16l3-6 3 6M10 14h4', 'B30B00'),
    'flightradar24': icon_badge('Flightradar24', 'M12 2v20M2 12l10-5 10 5M7 19l5-3 5 3', 'F6C343'),
    'network-analyzer': icon_badge('Network Analyzer', 'M12 3v6M5 15v-3h14v3M12 12v3M9 3h6v6H9zM2 15h6v6H2zM9 15h6v6H9zM16 15h6v6h-6z'),
    'shazam': 'Shazam-0088FF?style=flat-square&logo=shazam&logoColor=white',
    'smart-life': icon_badge('Smart Life', 'M3 11l9-8 9 8M5 10v11h14V10M10 21v-6h4v6', 'FF5A1F'),
    'ticktick': 'TickTick-4772FA?style=flat-square&logo=ticktick&logoColor=white',
    'youtube': 'YouTube-%23FF0000.svg?style=flat-square&logo=YouTube&logoColor=white',
    'youtube-music': 'YouTube_Music-FF0000?style=flat-square&logo=youtubemusic&logoColor=white',
    'facebook': 'Facebook-%231877F2.svg?style=flat-square&logo=Facebook&logoColor=white',
    'messenger': 'Messenger-00B2FF?style=flat-square&logo=messenger&logoColor=white',
    'twitter': 'Twitter-%231DA1F2.svg?style=flat-square&logo=x&logoColor=white',
    'instagram': 'Instagram-%23E4405F.svg?style=flat-square&logo=Instagram&logoColor=white',
    'threads': 'Threads-000000?style=flat-square&logo=Threads&logoColor=white',
    'tiktok': 'TikTok-%23000000.svg?style=flat-square&logo=TikTok&logoColor=white',
    'twitch': 'Twitch-%239146FF.svg?style=flat-square&logo=Twitch&logoColor=white',
    'reddit': 'Reddit-%23FF4500.svg?style=flat-square&logo=Reddit&logoColor=white',
    'pinterest': 'Pinterest-%23E60023.svg?style=flat-square&logo=Pinterest&logoColor=white',
    'lightroom': icon_badge('Adobe Lightroom', 'M4 4h16v16H4zM8 8v8h5M15 16v-6M15 12q1-2 3-2', '31A8FF'),
    'tumblr': 'Tumblr-%2336465D.svg?style=flat-square&logo=Tumblr&logoColor=white',
    'soundcloud': 'soundcloud-FF5500?style=flat-square&logo=soundcloud&logoColor=white',
    'duolingo': 'Duolingo-%234DC730.svg?style=flat-square&logo=Duolingo&logoColor=white',
    'viber': 'Viber-8B66A9?style=flat-square&logo=viber&logoColor=white',
    'discord': 'Discord-%235865F2.svg?style=flat-square&logo=discord&logoColor=white',
    'proton-mail': 'ProtonMail-8B89CC?style=flat-square&logo=protonmail&logoColor=white',
    'prime-video': icon_badge('Amazon Prime', 'M3 4h18v16H3zM10 8l6 4-6 4z', '0F79AF'),
    'telegram': 'Telegram-2CA5E0?style=flat-square&logo=telegram&logoColor=white',
    'adguard': 'Adguard-387D44?style=flat-square&logo=adguard&logoColor=white',
    'aliexpress': icon_badge('AliExpress', 'M3 4h2l3 11h11l2-8H6M9 20h.1M18 20h.1', 'FF4747'),
    'amazon-shopping': icon_badge('Amazon Shopping', 'M3 4h2l3 11h11l2-8H6M9 20h.1M18 20h.1'),
    'battery-guru': icon_badge('Battery Guru', 'M2 6h18v12H2zM22 10v4M12 8l-3 4h5l-3 4'),
    'brave-browser': 'Brave_Browser-FB542B?style=flat-square&logo=brave&logoColor=white',
    'camscanner': icon_badge('CamScanner', 'M3 8V3h5M16 3h5v5M21 16v5h-5M8 21H3v-5M7 8h10M7 12h10M7 16h6'),
    'eyeconcaller': icon_badge('EyeconCaller', 'M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12zM12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6z'),
    'fx-file-explorer': icon_badge('FX File Explorer', 'M3 6h7l2 3h9v11H3zM7 14h10'),
    'google-news': 'Google_News-174EA6?style=flat-square&logo=googlenews&logoColor=white',
    'google-photos': 'Google_Photos-4285F4?style=flat-square&logo=googlephotos&logoColor=white',
    'google-recorder': icon_badge('Google Recorder', 'M9 5a3 3 0 0 1 6 0v7a3 3 0 0 1-6 0zM5 11v1a7 7 0 0 0 14 0v-1M12 19v3M9 22h6'),
    'myfitnesspal': icon_badge('MyFitnessPal', 'M3 9v6M6 6v12M6 12h12M18 6v12M21 9v6'),
    'nova-launcher': icon_badge('Nova Launcher', 'M12 2l2.5 7.5L22 12l-7.5 2.5L12 22l-2.5-7.5L2 12l7.5-2.5z'),
    'photomath': icon_badge('Photomath', 'M3 8V3h5M16 3h5v5M21 16v5h-5M8 21H3v-5M8 12h8M12 8v8'),
    'pixiv': 'Pixiv-0096FA?style=flat-square&logo=pixiv&logoColor=white',
    'proton-vpn': 'Proton_VPN-6D4AFF?style=flat-square&logo=protonvpn&logoColor=white',
    'psiphon': icon_badge('Psiphon', 'M12 3l8 3v6c0 5-4 8-8 10-4-2-8-5-8-10V6zM8 12l3 3 5-6'),
    'rar': icon_badge('RAR', 'M4 3h16v18H4zM12 3v3h2v3h-2v3h2v3h-2v3'),
    'smart-launcher': icon_badge('Smart Launcher', 'M12 3l9 5-9 5-9-5zM3 12l9 5 9-5M3 16l9 5 9-5'),
    'solid-explorer-file-manager': icon_badge('Solid Explorer File Manager', 'M2 5h8l2 3h10l-3 12H2zM2 11h19'),
    'strava': 'Strava-FC5200?style=flat-square&logo=strava&logoColor=white',
    'tasker': icon_badge('Tasker', 'M7 3h10v18H7zM9 12l2 2 4-5'),
    'trakt': icon_badge('Trakt', 'M4 4h16v16H4zM8 8h8M8 12h5M8 16h8', 'ED1C24'),
    'terabox': icon_badge('TeraBox', 'M6 19h12a4 4 0 0 0 1-8 7 7 0 0 0-13-2 5 5 0 0 0 0 10zM12 15V9M9 12l3-3 3 3'),
    'tiktok-asia': 'TikTok_Asia-000000?style=flat-square&logo=tiktok&logoColor=white',
    'truecaller': icon_badge('Truecaller', 'M4 4h5l2 5-3 2q2 4 6 5l2-3 5 2v5C11 22 2 13 4 4z'),
    'waze': 'Waze-33CCFF?style=flat-square&logo=waze&logoColor=black',
    'whatsapp': 'WhatsApp-25D366?style=flat-square&logo=whatsapp&logoColor=white',
    'windscribe': icon_badge('Windscribe', 'M3 7h12a2 2 0 1 0-2-2M3 12h17a2 2 0 1 1-2 2M3 17h11a2 2 0 1 1-2 2'),
    'wps-office': icon_badge('WPS Office', 'M5 3h9l5 5v13H5zM14 3v5h5M8 12h8M8 16h8'),
    'zalo': 'Zalo-0068FF?style=flat-square&logo=zalo&logoColor=white',
}

ROOT = Path(__file__).resolve().parents[2]
INDEX = '  <summary><h2>List of available apps</h2></summary>'
MICROG = '## [MicroG RE:]'
LIBRARIES = '### ⚠️ Libraries and resources used in this repository:'
APK_LINK = re.compile(r'\[([^\]\n]+)\]\(\.\./\.\./releases/download/all/([\w.-]+\.apk)[ \t]*\)')
APP_HEADING = re.compile(r'^### (\[([^\]]+)\]\([^\n]*\))$', re.MULTILINE)
APP_PANEL = re.compile(
    r'^<details>\n  <summary><a name="([a-z0-9-]+)"></a><strong>([^\n]+?)</strong>[^\n]*</summary>\n\n'
    r'Original app: (\[([^\]]+)\]\([^\n]*\))$', re.MULTILINE
)
BADGE = 'https://img.shields.io/badge/Add_to-Obtainium-2D7D46'
REDIRECT = 'https://apps.obtainium.imranr.dev/redirect?r='
GENERATED_BADGE = re.compile(r' *\[!\[Add to Obtainium\]\(' + re.escape(BADGE) + r'\)\]\(' + re.escape(REDIRECT) + r'[^\s)]+\)')


# Remove only known ABI tokens, not provider, release channel or edition names.
ABI = re.compile(r'-(?:arm64-v8a|armeabi-v7a|x86_64|x86)(?=-|\.apk$)')


def asset_family(filename):
    # Upstream lists this double-beta filename alongside the universal beta.
    if filename == 'reddit-beta-arm64-v8a-beta-revanced-extended.apk':
        return 'reddit-beta-revanced-extended.apk'
    return ABI.sub('', filename)


def obtainium_url(repository, filenames):
    url = f'https://github.com/{repository}'
    family = asset_family(filenames[0])
    name = family.removesuffix('.apk')
    # Match only documented assets within this family. Obtainium then filters
    # those candidates using Android's supported ABIs.
    alternatives = '|'.join(re.escape(filename) for filename in sorted(set(filenames)))
    settings = {
        'apkFilterRegEx': '^(?:' + alternatives + ')$',
        'autoApkFilterByArch': True,
        'useLatestAssetDateAsReleaseDate': True,
        'releaseDateAsVersion': True,
        'versionDetection': False,
        'appName': name,
    }
    config = {
        'id': hashlib.sha256(f'{url}/{family}'.encode()).hexdigest()[:12],
        'url': url,
        'author': repository.split('/')[0],
        'name': name,
        'additionalSettings': json.dumps(settings, separators=(',', ':')),
        'overrideSource': 'GitHub',
        'allowIdChange': True,
    }
    payload = quote(json.dumps(config, separators=(',', ':')), safe='')
    return f'{REDIRECT}obtainium://app/{payload}'


# Recognize the maintainer's generated HTML rows as well as original Markdown.
HTML_ROW = re.compile(
    r'  <tr>\n    <td><a href="(\.\./\.\./releases/download/all/[\w.-]+\.apk)[ \t]*">([^<]+)</a></td>\n'
    r'    <td>(?:<a href="' + re.escape(REDIRECT) + r'[^"\n]+"><img src="'
    + re.escape(BADGE) + r'" alt="Add to Obtainium"></a>)?</td>\n  </tr>\n'
)
TABLE = re.compile(r'(?:^\|[^\n]*\n?)+', re.MULTILINE)
HTML_TABLE = re.compile(r'^<table>\n(.*?)^</table>', re.MULTILINE | re.DOTALL)
STANDALONE = re.compile(r'^' + APK_LINK.pattern + r'[ \t]*$', re.MULTILINE)
APK_PATH = '../../releases/download/all/'


def obtainium_badge(repository, filenames):
    return f'[![Add to Obtainium]({BADGE})]({obtainium_url(repository, filenames)})'


def render_download_line(links, repository, title=''):
    # A single wrapping list item per channel (or untitled download block).
    title = re.sub(r'^(\[?)(Stable|Beta) version(?=\]|$)', r'\1\2', title)
    # Keep one badge per asset family, after that family's architecture links.
    groups = {}
    for label, filename in links:
        groups.setdefault(asset_family(filename), []).append((label, filename))
    parts = []
    for family in groups.values():
        family.sort(key=lambda link: link[0] != 'Universal')
        downloads = ' · '.join(f'[{label}]({APK_PATH}{filename})' for label, filename in family)
        parts.append(downloads + ' ' + obtainium_badge(repository, [filename for _, filename in family]))
    prefix = f'**{title}** — ' if title else ''
    return '- ' + prefix + ' · '.join(parts)


def render_downloads(body, repository):
    # Accept the compact format as well as legacy Markdown and HTML tables.
    # Strip only our own badges; keep notes, provider headings and nested details.
    def render_compact(match):
        line = match.group(0)
        if APK_PATH not in line:
            return line
        content = GENERATED_BADGE.sub('', line[2:])
        title = ''
        if content.startswith('**'):
            title, separator, content = content[2:].partition('** — ')
            if not separator:
                raise ValueError('Unexpected download list title')
        links = []
        for part in content.split(' · '):
            link = APK_LINK.fullmatch(part)
            if not link:
                raise ValueError('Unexpected download list item: ' + part)
            links.append(link.groups())
        return render_download_line(links, repository, title)

    body = re.sub(r'^- [^\n]+$', render_compact, body, flags=re.MULTILINE)

    def render_html(match):
        rows = list(HTML_ROW.finditer(match.group(1)))
        if not rows or ''.join(row.group(0) for row in rows) != match.group(1):
            if APK_PATH in match.group(0):
                raise ValueError('Unexpected HTML download table')
            return match.group(0)
        links = [(unescape(row.group(2)), row.group(1).removeprefix(APK_PATH).strip()) for row in rows]
        return render_download_line(links, repository)

    body = HTML_TABLE.sub(render_html, body)

    def split_cells(line):
        line = line.strip()
        return [cell.strip() for cell in line.removeprefix('|').removesuffix('|').split('|')]

    def render_markdown(match):
        block = match.group(0)
        if not APK_LINK.search(block):
            return block
        header, divider, *rows = map(split_cells, GENERATED_BADGE.sub('', block).splitlines())
        # Old tables contain one or two channels, or a channel and a badge column.
        if len(header) not in (1, 2) or len(divider) != len(header):
            raise ValueError('Unexpected download table header: ' + block.splitlines()[0])
        if any(not re.fullmatch(r':?-+:?', cell) for cell in divider):
            raise ValueError('Unexpected download table separator')
        lines = []
        for column, title in enumerate(header):
            if not title:
                if any(len(row) > column and row[column] for row in rows):
                    raise ValueError('Unexpected content in badge column')
                continue
            links = []
            for row in rows:
                if len(row) > len(header):
                    raise ValueError('Unexpected download table column')
                if column >= len(row) or not row[column]:
                    continue
                link = APK_LINK.fullmatch(row[column])
                if not link:
                    raise ValueError('Unexpected download table cell: ' + row[column])
                links.append(link.groups())
            if links:
                lines.append(render_download_line(links, repository, title))
        return '\n'.join(lines) + ('\n' if block.endswith('\n') else '')

    body = TABLE.sub(render_markdown, body)
    # Legacy standalone links may already have a generated Markdown badge.
    body = re.sub(r'^\[[^\n]+$', lambda match: GENERATED_BADGE.sub('', match.group(0))
                  if APK_LINK.match(match.group(0)) else match.group(0), body, flags=re.MULTILINE)
    group = re.compile(STANDALONE.pattern + r'(?:\n[ \t]*\n' + STANDALONE.pattern + r')*', re.MULTILINE)
    body = group.sub(lambda match: render_download_line(STANDALONE.findall(match.group(0)), repository), body)
    # Adjacent channel list items form a single compact Markdown list.
    return re.sub(r'(^- [^\n]*' + re.escape(APK_PATH) + r'[^\n]*)\n\n(?=- [^\n]*'
                  + re.escape(APK_PATH) + r')', r'\1\n', body, flags=re.MULTILINE)


BACK_TO_INDEX = '[↑ Back to app index](#app-index)'
PROVIDER = re.compile(
    r'^(?:#### (\[([^\]\n]+?):?\]\([^\n]+\))|\*\*(\[([^\]\n]+?):?\]\([^\n]+\))\*\*)$',
    re.MULTILINE,
)
# Generated provider panels never contain another details block; existing
# legacy/Lite panels are kept at their original nesting level.
PROVIDER_PANEL = re.compile(
    r'^<details>\n  <summary><strong>[^\n]+</strong></summary>\n\n'
    r'(\*\*\[[^\n]+\*\*\n(?:(?!^</?details\b)[\s\S])*?)\n\n</details>$', re.MULTILINE
)


def render_providers(body):
    # Unwrap our own panels before counting so regeneration and adding a new
    # provider both work. Plain bold provider links are also accepted.
    body = PROVIDER_PANEL.sub(r'\1', body)
    starts, ends = [], []
    depth = 0
    offset = 0
    for line in body.splitlines(keepends=True):
        if line.startswith('<details'):
            if depth == 0:
                ends.append(offset)
            depth += 1
        elif line.strip() == '</details>':
            depth -= 1
        elif depth == 0 and (match := PROVIDER.fullmatch(line.rstrip('\n'))):
            starts.append((offset, match.group(2) or match.group(4)))
            ends.append(offset)
        offset += len(line)
    if depth != 0:
        raise ValueError('Unbalanced details in app body')
    if len(starts) > 1:
        # Process backwards to keep the original offsets valid.
        for start, name in reversed(starts):
            end = next((position for position in ends if position > start), len(body))
            content = body[start:end].strip()
            content = PROVIDER.sub(lambda m: '**' + (m.group(1) or m.group(3)) + '**', content)
            panel = ('<details>\n  <summary><strong>' + escape(name) + '</strong></summary>\n\n'
                     + content + '\n\n</details>')
            body = body[:start] + panel + ('\n\n' if end < len(body) else '') + body[end:]
    body = PROVIDER.sub(lambda m: '**' + (m.group(1) or m.group(3)) + '**', body)
    return body, len(starts)


def app_anchor(name):
    return name.lower().replace(' ', '-')


def read_app_sections(catalog):
    # Anchors in the summaries remain visible even when panels are closed.
    # Read both the new panels and the previous heading/separator layout.
    panels = list(APP_PANEL.finditer(catalog))
    if panels:
        microg = catalog[:panels[0].start()].strip().removesuffix('---').strip()
        apps = []
        for i, panel in enumerate(panels):
            end = panels[i + 1].start() if i + 1 < len(panels) else len(catalog)
            body = catalog[panel.end():end].strip()
            if not body.endswith('\n</details>'):
                raise ValueError('Missing app panel closing tag: ' + panel.group(1))
            apps.append((panel.group(4).rstrip(':'), panel.group(3), body.removesuffix('\n</details>').strip()))
        return microg, apps

    microg, *sections = re.split(r'^---[ \t]*$', catalog, flags=re.MULTILINE)
    apps = []
    for section in sections:
        section = section.strip()
        if not section:
            continue
        heading = APP_HEADING.match(section)
        if not heading or APK_PATH not in section:
            raise ValueError('Unexpected app section: ' + section.splitlines()[0])
        body = APP_HEADING.sub(lambda match: '#' + match.group(0), section[heading.end():]).strip()
        apps.append((heading.group(2).rstrip(':'), heading.group(1), body))
    return microg.strip(), apps


def generate_readme(readme, repository):
    # Keep introductory text, dependency information and credits intact.
    index_start = readme.index(INDEX) + len(INDEX)
    catalog_start = readme.index(MICROG, index_start)
    index_end = readme.rindex('</details>', index_start, catalog_start)
    catalog_end = readme.index(LIBRARIES, catalog_start)
    microg, apps = read_app_sections(readme[catalog_start:catalog_end])
    priority = {name.casefold(): position for position, name in enumerate(POPULAR_APPS)}
    apps.sort(key=lambda app: (priority.get(app[0].casefold(), len(priority)), app[0].casefold()))

    popular, other, panels = [], [], []
    letters = {}
    anchors = set()
    for name, original, body in apps:
        anchor = app_anchor(name)
        if not re.fullmatch(r'[a-z0-9-]+', anchor) or anchor in anchors or APK_PATH not in body:
            raise ValueError('Unexpected or duplicate app anchor: ' + anchor)
        anchors.add(anchor)
        badge = APP_BADGES.get(anchor)
        if badge is None:
            badge = icon_badge(name, APP_ICON)
        (popular if name.casefold() in priority else other).append(
            f'[![{name}](https://img.shields.io/badge/{badge})](#{anchor})'
        )
        if name.casefold() not in priority:
            letter = name[0].upper() if name[0].isalpha() else '0–9'
            letters.setdefault(letter, anchor)
        body = body.removeprefix('Requires [MicroG RE](#microg-re)\n\n')
        body = body.removesuffix('\n\n' + BACK_TO_INDEX).strip()
        body, provider_count = render_providers(render_downloads(body, repository))
        suffix = f' · {provider_count} providers' if provider_count > 1 else ''
        if provider_count == 0 and '<summary>Outdated patches</summary>' in body:
            suffix = ' · Outdated patches only'
        dependency = 'Requires [MicroG RE](#microg-re)' if name in (
            'YouTube', 'YouTube Music', 'Google Photos') else ''
        panels.append('\n'.join((
            '<details>',
            f'  <summary><a name="{anchor}"></a><strong>{escape(name)}</strong>{suffix}</summary>', '',
            'Original app: ' + original, '',
            *([dependency, ''] if dependency else []),
            body, '', BACK_TO_INDEX, '', '</details>',
        )))

    index = [
        f'**Jump to an app** ({len(apps)} downloadable apps)',
        '**Popular:**\n\n' + '\n'.join(popular),
        '**Browse A–Z:** ' + ' · '.join(f'[{letter}](#{anchor})' for letter, anchor in letters.items()),
        '<details>\n  <summary>All other app icons (A–Z) · ' + str(len(other)) + '</summary>\n\n'
        + '\n'.join(other) + '\n\n</details>',
        '**Dependency:** [MicroG RE](#microg-re) · **Help:** [FAQ](docs/Frequently%20Asked%20Questions.md)',
    ]
    if '\n### tvQuickActions Free\n' in readme[catalog_end:]:
        index.append('**Compatibility-gated build:** [tvQuickActions Free](#tvquickactions-free)')
    index.extend((
        '**Quick start:** Choose an app, expand its name, then select a provider (if needed). '
        'Choose a channel if offered, then tap an APK link; use Universal if unsure and available.',
        'For automatic updates, use the Add to Obtainium badge for your chosen build family '
        'to import it into [Obtainium](https://github.com/ImranR98/Obtainium). '
        'It attempts to select a compatible APK by CPU architecture; if needed, select one manually. '
        'Stable, Beta and other editions remain separate.',
    ))
    intro = readme[:index_start].replace('<details>\n' + INDEX, '<details open>\n' + INDEX)
    if '<a name="app-index"></a>' not in intro:
        intro = intro.replace('<details open>\n' + INDEX, '<a name="app-index"></a>\n\n<details open>\n' + INDEX)
    intro += '\n\n' + '\n\n'.join(index) + '\n\n' + readme[index_end:catalog_start]
    catalog = microg + '\n\n---\n\n' + '\n\n'.join(panels)
    result = intro + catalog + '\n\n' + readme[catalog_end:]
    # Check that every download path survives the layout conversion exactly once
    # per original occurrence (including any repeated asset names).
    paths = re.compile(re.escape(APK_PATH) + r'[\w.-]+\.apk')
    if Counter(paths.findall(readme)) != Counter(paths.findall(result)):
        raise ValueError('Download paths changed while generating the catalog')
    return result


def main():
    parser = argparse.ArgumentParser(description='Refresh the README app catalog and Obtainium badges.')
    parser.add_argument('--repository', default='FiorenMas/Revanced-And-Revanced-Extended-Non-Root')
    parser.add_argument('--input', type=Path, default=ROOT / 'README.md')
    destination = parser.add_mutually_exclusive_group()
    destination.add_argument('--output', type=Path)
    destination.add_argument('--check', action='store_true', help='Fail if the input README needs regeneration.')
    args = parser.parse_args()
    if not re.fullmatch(r'[\w.-]+/[\w.-]+', args.repository):
        parser.error('--repository must be OWNER/REPO')
    original = args.input.read_text(encoding='utf-8')
    result = generate_readme(original, args.repository)
    if args.check:
        if result != original:
            parser.exit(1, 'README needs regeneration.\n')
    elif args.output:
        args.output.write_text(result, encoding='utf-8')
    else:
        print(result, end='')


if __name__ == '__main__':
    main()
