#!/usr/bin/env python3
"""
Open GitHub for the current directory, or for the given file/directory.
Uses the current branch, or the current commit if HEAD is detached.
Opens `origin` if it points to GitHub.  Otherwise opens the GitHub remote,
asking which one (with fzf) if there's more than one.  With no GitHub remotes
at all, falls back to `origin`.

Usage:

    open-github.py [<path>]

Meant to be run from the `git gh` alias (which sets GIT_PREFIX).
"""

import os
import re
import subprocess
import sys
from urllib.parse import quote


def run(*args):
    return subprocess.run(args, capture_output=True, text=True, check=True).stdout.strip()


def web_url(remote_url):
    m = re.match(r'(?:git@|ssh://git@|https://(?:[^@/]+@)?)([^:/]+)[:/](.+?)(?:\.git)?/?$', remote_url)
    return f'https://{m.group(1)}/{m.group(2)}' if m else None


def is_github(url):
    return bool(url) and url.startswith('https://github.com/')


def choose(remotes):
    lines = ''.join(f'{name}\t{url}\n' for name, url in remotes.items())
    result = subprocess.run(
        ['fzf', '--height=~100%', '--prompt=remote> '],
        input=lines, stdout=subprocess.PIPE, text=True,
    )
    if result.returncode != 0:  # cancelled
        sys.exit(result.returncode)
    return remotes[result.stdout.split('\t')[0]]


def base_url():
    remotes = {name: run('git', 'remote', 'get-url', name) for name in run('git', 'remote').splitlines()}
    origin = web_url(remotes.get('origin', ''))
    if is_github(origin):
        return origin

    github = {name: web_url(url) for name, url in remotes.items() if is_github(web_url(url))}
    if len(github) > 1:
        return choose(github)
    if github:
        return next(iter(github.values()))

    sys.exit('no GitHub remote')


def main():
    # git aliases run at repo root; GIT_PREFIX is the original cwd relative to it
    prefix = os.environ.get('GIT_PREFIX', '')
    arg = sys.argv[1] if len(sys.argv) > 1 else ''

    toplevel = run('git', 'rev-parse', '--show-toplevel')
    original_cwd = os.path.join(toplevel, prefix)
    full_path = os.path.normpath(os.path.join(original_cwd, arg))
    rel_path = os.path.relpath(full_path, toplevel)

    if rel_path.startswith('..'):
        sys.exit(f'{arg}: outside of repository')

    ref = run('git', 'rev-parse', '--abbrev-ref', 'HEAD')
    if ref == 'HEAD':  # detached
        ref = run('git', 'rev-parse', 'HEAD')

    base = base_url()
    url = f'{base}/tree/{quote(ref)}'
    if rel_path != '.':
        kind = 'tree' if os.path.isdir(full_path) else 'blob'
        url = f'{base}/{kind}/{quote(ref)}/{quote(rel_path)}'

    subprocess.run(['open', url], check=True)


if __name__ == '__main__':
    main()
