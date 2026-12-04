#!/usr/bin/env python3
"""
Open GitHub for the current directory, or for the given file/directory.
Uses the current branch, or the current commit if HEAD is detached.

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

    remote = run('git', 'remote', 'get-url', 'origin')
    m = re.match(r'(?:git@|ssh://git@|https://)([^:/]+)[:/](.+?)(?:\.git)?/?$', remote)
    if not m:
        sys.exit(f'unsupported remote: {remote}')
    base = f'https://{m.group(1)}/{m.group(2)}'
    url = f'{base}/tree/{quote(ref)}'
    if rel_path != '.':
        kind = 'tree' if os.path.isdir(full_path) else 'blob'
        url = f'{base}/{kind}/{quote(ref)}/{quote(rel_path)}'

    subprocess.run(['open', url], check=True)


if __name__ == '__main__':
    main()
