#!/usr/bin/env python
# encoding: utf-8
"""
Run minimal interactive Git rebase.

Usage:

    python rebase.py [<arguments>]

If the latest commit starts with "auto: ", rebase all such commits in a row,
plus one more.

When working on a non-master branch, rebase `master..branch`.  When
working on master, rebase `origin..HEAD`; if there is no origin, rebase
last seven commits.

If called during a rebase, run `rebase --continue`.  If called with a number
argument, run `rebase --interactive HEAD~<number>`.  If called with any other
arguments, act as an alias.
"""

from subprocess import PIPE, Popen, call, check_output
from sys import argv

from git import Git


__author__ = 'Maciej Konieczny <hello@narf.pl>'


AUTO_PREFIX = 'auto: '


def _auto_commits_range():
    """Return the number of commits to rebase to cover the trailing run of
    "auto: " commits plus one, or None if the latest commit isn't one."""
    subjects = check_output(
        ['git', 'log', '--format=%s'], universal_newlines=True
    ).splitlines()
    if not subjects or not subjects[0].startswith(AUTO_PREFIX):
        return None
    auto = 0
    for subject in subjects:
        if not subject.startswith(AUTO_PREFIX):
            break
        auto += 1
    # can't rebase the initial commit
    return min(auto + 1, len(subjects) - 1)


def _main():
    # stop if there's no repo
    git = Git()

    # set command and read commandline arguments
    command = 'git rebase '
    args = ' '.join(argv[1:])

    if args:
        try:
            number = int(args)
        except ValueError:
            command += args
        else:
            command += '--interactive HEAD~%d' % number
    else:
        if git.branch.startswith('(no branch'):
            command += '--continue'
        elif auto_number := _auto_commits_range():
            command += '--interactive HEAD~%d' % auto_number
        else:
            commit_range = git.minimal_commit_range or ''

            # get number of commits
            number_of_commits = 0
            for line in Popen(
                'git shortlog {0} --summary'.format(commit_range),
                shell=True, stdout=PIPE
            ).stdout:
                number_of_commits += int(line.split()[0])

            # if there is no origin, rebase last seven commits
            if not commit_range:
                number_of_commits -= 1  # can't rebase initial commit
                max_number = 7
                if number_of_commits > max_number:
                    number_of_commits = max_number

            command += '--interactive HEAD~' + str(number_of_commits)

    call(command, shell=True)

if __name__ == '__main__':
    _main()
