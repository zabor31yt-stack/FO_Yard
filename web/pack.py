"""Puts the packed browser client, the page around it and the server into one folder that runs on one computer."""
import argparse
import re
import shutil
import stat
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def swap(text: str, old: str, new: str) -> str:
    if text.count(old) != 1:
        raise SystemExit(f'The engine page changed, not found exactly once: {old!r}')
    return text.replace(old, new)


def make_page(source: str) -> str:
    page = (ROOT / 'web/page.html').read_text(encoding='utf-8')
    page = swap(page, '/*CURSORS*/null', (ROOT / 'cursor.json').read_text(encoding='utf-8').strip())
    text = swap(source, "  <script type='text/javascript'>\n    var statusElement", page + "  <script type='text/javascript'>\n    var statusElement")
    text = re.sub(r'<title>.*?</title>', '<title>FOnline: Yard and Quarry</title>\n  <meta name="viewport" content="width=device-width,initial-scale=1">', text, count=1)
    size = """    Object.defineProperty(Module, 'foScreenWidth', { enumerable: true, get: function () { return window.foSize()[0]; } });
    Object.defineProperty(Module, 'foScreenHeight', { enumerable: true, get: function () { return window.foSize()[1]; } });
"""
    return swap(text, "    Module.setStatus('Downloading...');", size + "    Module.setStatus('Downloading...');")


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument('--client', type=Path, required=True, help='folder made by package.py for the browser')
    p.add_argument('--server', type=Path, required=True, help='FOMM_ServerHeadless for this computer')
    p.add_argument('--page-server', type=Path, required=True)
    p.add_argument('--baking', type=Path, required=True, help='Baking folder of the same build')
    p.add_argument('--out', type=Path, required=True)
    a = p.parse_args()

    game = a.out / 'game'
    shutil.copytree(a.client, game / 'web', ignore=shutil.ignore_patterns('*.py', '*.zip'))
    index = game / 'web/index.html'
    index.write_text(make_page(index.read_text(encoding='utf-8')), encoding='utf-8')
    shutil.copytree(a.baking, game / 'Baking')
    shutil.copy(ROOT / 'FOnlineMinimalMultiplayer.fomain', game)
    (game / 'Workspace').mkdir()
    for name in ('TutorialChannel.key', 'TutorialChannel.pub'):
        shutil.copy(ROOT / 'Workspace' / name, game / 'Workspace')
    shutil.copy(ROOT / 'Engine/LICENSE', game / 'ENGINE-LICENSE.txt')
    for source, target in ((a.server, game / 'server'), (a.page_server, game / 'page-server'), (ROOT / 'web/Start.command', a.out / 'Start.command')):
        shutil.copy(source, target)
        target.chmod(target.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)


if __name__ == '__main__':
    main()
