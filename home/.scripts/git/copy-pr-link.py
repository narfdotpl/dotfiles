#!/usr/bin/env python3
"""
Copy the current branch's PR to the clipboard as rich text for pasting into Slack:
the PR emoji, the title as a link, and the line difference summary as code.
HTML, web archive and plain text flavors are set.

Usage:

    copy-pr-link.py
"""

import base64
import json
import plistlib
import subprocess
import sys
from html import escape


def main():
    result = subprocess.run(
        ['gh', 'pr', 'view', '--json', 'title,url,additions,deletions'],
        capture_output=True, text=True,
    )
    if result.returncode != 0:
        sys.exit(result.stderr.strip() or 'gh pr view failed')

    pr = json.loads(result.stdout)
    title, url = pr['title'], pr['url']
    diff = f"+{pr['additions']} -{pr['deletions']}"

    html = f'<meta charset="UTF-8">:pr: <a href="{escape(url, quote=True)}">{escape(title)}</a> <code>{diff}</code>'
    # Slack seems to need the web archive flavor (like a copy from Safari) to keep the link
    webarchive = base64.b64encode(plistlib.dumps({
        'WebMainResource': {
            'WebResourceData': html.encode(),
            'WebResourceFrameName': '',
            'WebResourceMIMEType': 'text/html',
            'WebResourceTextEncodingName': 'UTF-8',
            'WebResourceURL': 'about:blank',
        },
    }, fmt=plistlib.FMT_BINARY)).decode()

    # AppleScript records drop the HTML flavor, so write all flavors via NSPasteboard (JXA)
    script = """
    ObjC.import('AppKit');
    function run(argv) {
      const pb = $.NSPasteboard.generalPasteboard;
      pb.clearContents;
      pb.setStringForType($(argv[0]), 'public.html');
      pb.setStringForType($(argv[1]), 'public.utf8-plain-text');
      const data = $.NSData.alloc.initWithBase64EncodedStringOptions($(argv[2]), 0);
      pb.setDataForType(data, 'com.apple.webarchive');
    }
    """
    subprocess.run(['osascript', '-l', 'JavaScript', '-e', script, html, f':pr: {title} {diff}', webarchive], check=True)
    print(f':pr: {title} `{diff}`')


if __name__ == '__main__':
    main()
