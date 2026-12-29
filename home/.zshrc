# .zshrc -- Z shell configuration file
#
# Maciej Konieczny <hello@narf.pl>
# https://github.com/narfdotpl/dotfiles


#------------
#  language
#------------

export LANG=en_US.UTF-8
export LC_ALL=$LANG


#--------------
#  dark magic
#--------------

# increase file descriptor limit:
# macOS defaults to 256(?), too low for git repos with many objects
ulimit -n 4096


#-------------
#  GNU stuff
#-------------

# try to use GNU cal
if [[ -x "`which gcal`" ]]; then
    cal() {
        gcal --starting-day=monday --highlighting=\|:\| "$@" | grcat conf.gcal | tr '|' ' '
    }
fi

# try to use GNU ls
if [[ -x "`which gls`" ]]; then
    ls() {gls "$@"}
fi

# try to use GNU sort (with "version sorting" a'la OS X Finder)
if [[ -x "`which gsort`" ]]; then
    sort() {gsort --version-sort "$@"}
fi


#----------
#  editor
#----------

export EDIT='hx'
export EDITOR=$EDIT

# `edit .zshrc`, `echo foo | edit`, `edit` == `edit .`
edit() {
    # check if stdin refers to terminal
    if [[ -t 0 ]]; then
        if [[ "$@" = "" ]]; then
            eval "$EDIT ."
        else
            eval "$EDIT $@"
        fi
    else
        eval "$EDIT -"
    fi
}


#------
#  ls
#------

# display names in column, append type indicators and ignore
# compiled/optimized Python code and Vim swap
column_ls() {
    ls -1F $@ | awk '{
        if (!($0 ~ /\.(py[co]|sw[nop]).?$/))
            printf("%s\n", $0)
    }' | sort | more
}


#-------
#  fzf
#-------

source ~/.fzf.zsh


#--------------
#  completion
#--------------

# use completion provided by homebrew
fpath=($HOMEBREW_PREFIX/share/zsh/site-functions $fpath)

# init
autoload -U compinit && compinit

# make completion lists as compact as possible
setopt list_packed

# list by lines
setopt list_rows_first


#-----------
#  history
#-----------

# log 10k commands
HISTSIZE=10000
SAVEHIST=$HISTSIZE
HISTFILE=~/.zsh_history

# append to HISTFILE when command is typed
setopt inc_append_history

# log timestamps
setopt extended_history

# if command is preceded with a space, don't log it
setopt hist_ignore_space

# if command duplicates any older one, don't show older ones
setopt hist_ignore_all_dups

# if command duplicates the *previous* one, don't log it
setopt hist_save_no_dups


#-------------
#  zsh magic
#-------------

autoload -U zmv


#----------
#  prompt
#----------

# subject PROMPT string to parameter expansion, command substitution,
# and arithmetic expansion
setopt prompt_subst

# set color names
DEFAULT=$'%{\e[0m%}'
RED=$'%{\e[0;31m%}'
GREEN=$'%{\e[0;32m%}'
BLUE=$'%{\e[0;34m%}'
WHITE=$'%{\e[0;37m%}'

# show short path, git info and ">" sign
PROMPT='${BLUE}%3~${GREEN}$(~/.scripts/git/prompt/git-prompt) ${WHITE}>${DEFAULT} '

# show non-zero exit code
RPROMPT='${RED}%(0?..%?)${DEFAULT}'


#------------
#  bindings
#------------

# ctrl + a/e
bindkey '^a' beginning-of-line
bindkey '^e' end-of-line

# up/down arrow: ipython-like history
bindkey '^[[A' history-beginning-search-backward
bindkey '^[[B' history-beginning-search-forward

# alt + left/right: jump one word backward/forward
bindkey '^[^[[D' emacs-backward-word
bindkey '^[^[[C' emacs-forward-word

# forward delete
bindkey '^[[3~' delete-char


#-----------
#  aliases
#-----------

# alias and
alias -g :='&&'

# execute last command and use its output
#
# example:
#
#     > find . -name "foo*py"
#     ./qwe/rty/foobar.py
#     > git log ^
#     af2a1af added foobar.py
#
alias -g ^='$(fc -e - 2> /dev/null)'

# get nth word
#
# example:
#
#   > echo foo bar baz | 2
#   bar
#
alias 1="awk '{ print \$1 }'"
alias 2="awk '{ print \$2 }'"
alias 3="awk '{ print \$3 }'"
alias 4="awk '{ print \$4 }'"
alias 5="awk '{ print \$5 }'"

# go to login screen
alias a='afk'
alias ae='afk; exit'
alias afk='tell spotify to pause && suspend && pmset displaysleepnow'
alias suspend='/System/Library/CoreServices/Menu\ Extras/User.menu/Contents/Resources/CGSession -suspend && sleep 4'

# run homebrew
alias b='brew'

# quietly update homebrew and list outdated tools
alias bu='brew update 2> /dev/null; brew outdated'

# change directory
c() {cd $1 > /dev/null}
compdef c=cd
alias ,='c -'
alias ..='cd ../..'
alias ...='cd ../../..'
alias /='cd -P .'

# change directory or source file
.() {
    if [ $# -eq 0 ]; then
        cd ..
    else
        source "$@"
    fi
}

# run calendar
alias ca='cal'

# change directory to the one opened in finder
alias cc='c "`tell finder to get the name of the first window`"'

# use fuzzy search to change directories
cf() {
    cd "$(fd --type d | fzf || echo .)"
}

# clear terminal screen
alias cl='clear'

# copy directories without fuss
alias cp='cp -r'

# copy (working directory) path
cpwd() {
    # get working directory path
    local _path="`pwd`"

    # append first argument to path
    if [[ "$1" != '' ]]; then
        _path="$_path/$1"
    fi

    # copy quoted path to clipboard
    echo -n "'$_path'" | pbcopy
}

# copy (working directory) path relative to repo root
rel() {
    local root subdir
    root=$(git rev-parse --show-toplevel 2>/dev/null) || return 1
    subdir=$(pwd -P)  # untangle symlinks, like `cd -P .`
    subdir=${subdir#$root}
    subdir=${subdir#/}
    echo -n "${subdir:+$subdir/}$1" | pbcopy
}

# go to desktop
alias d='cd ~/Desktop'

# deactivate virtualenv
alias de='pyenv deactivate'

# show date and time (example: 2011-06-04 09:54:07, Saturday)
alias dt='date "+%Y-%m-%d %H:%M:%S, %A"'

# show duplicate lines, e.g.: `rg --no-filename '^class' | dup`
alias dup='sort | uniq -D | uniq'

# edit
alias e='edit'

# edit files (and directories) returned by previous command (I use this
# after `rg --files-with-matches`)
alias ee='edit $(fc -e - 2> /dev/null)'

# edit file selected with fzf
ef() {
    local file="$(fzf -0 -1 -q "$*")"
    [[ "$file" != "" ]] && edit "$file"
}

# edit .gitconfig
alias eg='(h && e .config/git/config)'

# edit helix config
alias eh='(h && e .config/helix/config.toml)'

# edit ghostty config
alias et='(h && e .config/ghostty/config)'

# edit .vimrc
alias ev='(h && e .vimrc)'

# exit
alias ex='exit'

# edit *this* file
alias ez='(h && e .zshrc)'

# open Things
alias f="t.focus"
alias n="t.now"

# find with fuzzy matching
fdf() {
    fd | fzf -1 -q "$*"
}

# flush dns
alias flushdns='dscacheutil -flushcache'

# screw you, Docker
fudocker() {
    docker image prune --all
    docker system prune
}

# screw you, Xcode
fuxcode() {
    quit simulator
    quit xcode
    rm -rf ~/Library/Developer/Xcode/DerivedData
    sudo rm -rf /System/Library/Caches/com.apple.coresymbolicationd
    snapshot reset_simulators
    # sudo reboot
}

# change video to gif (QuickTime Player, File, New Screen Recording)
gifify() {
    local gif=${1%.*}.gif

    ffmpeg -i $1 -pix_fmt rgb24 -r 25 -f gif - 2> /dev/null |
    gifsicle --scale=0.5 --optimize=3 --delay=4 > $gif

    qlmanage -p $gif > /dev/null 2>&1
}

# run git (use git log alias if no arguments are given)
g() {
    if [ $# -eq 0 ]; then
        git l
    else
        git "$@"
    fi
}
compdef g=git

# go to ~/dotfiles/home
alias h='c home'

# start http server
alias http='open http://`ip`:8000/; python3 -m http.server'

# update dotfiles
hup() {
    c ~/dotfiles
    g m
    ./install
}

# get local IP addresses
alias ip="ifconfig | rg 'inet 192' | awk '{ print \$2 }' | sort -u"

# list directory contents
alias ll='ls -Fal --time-style=long-iso | more'
alias l='column_ls'
alias l/='column_ls -d *(/)'  # directories
alias l.='column_ls -d *(.)'  # files
alias l@='column_ls -d *(@)'  # links
alias .l='column_ls -d .*'    # hidden stuff

# create directory (and intermediate directories) and go there
m() {mkdir -p $1 && cd $1}

# open markdown file in cmux
md() { cmux markdown "$@" }
_md() { _path_files -g '*.md *.markdown' }
compdef _md md

# exclude matching lines
alias not='rg --invert-match'

# open
o() {
    if [ $# -eq 0 ]; then
        open .
    else
        open $*
    fi
}

# run python
alias p='python3'

# activate virtualenv
alias pa='pyenv activate $(basename $(pwd))'

# use paste board without ⇥
alias pbc='pbcopy'

# list installed python packages
alias pf='pip freeze'

# ping google
alias pg='ping -c 5 google.com'

# ripgrep
alias rgl='rg -l'

# don't type so much when working on my websites
alias r='pa; ./manage.py runserver'

# quit an app
quit() { tell $1 to quit }

# reload safari
reload-safari() {
    rg -l . | peat -i 500 "tell Safari to 'do JavaScript \"window.location.reload()\" in front document'"
}

# brutally remove
alias rf='rm -rf'

# go to sandbox
alias s='cd ~/sandbox'

# open claude code
alias hai='claude --model haiku'
alias son='claude --model sonnet'
alias opu='claude --model opus'

# open Things
t.cele()        { open 'things:///show?id=anytime&filter=cele' }
t.focus()       { open 'things:///show?id=today&filter=focus' }
t.komputer()    { open 'things:///show?id=anytime&filter=focus,komputer' }
t.llm()         { open 'things:///show?id=anytime&filter=llm' }
t.nadchodzace() { open 'things:///show?id=upcoming&filter=wa%C5%BCne' }
t.now()         { open 'things:///show?id=today&filter=now' }
t.poranek()     { open 'things:///show?id=today&filter=poranek' }
t.wazne()       { open 'things:///show?id=today&filter=wa%C5%BCne' }
t() {
    eval $(print -l ${(k)functions[(I)t.*]} | sort | fzf --cycle)
}

# complete open task from Things' Today list by its exact name, if it exists
things-complete-task() {
    osascript - "$1" <<'EOF'
on run argv
    set taskName to item 1 of argv
    tell application "Things3"
        set tasks to to dos of list id "TMTodayListSource" whose name is taskName and status is open
        if tasks is not {} then set status of item 1 of tasks to completed
    end tell
    return
end run
EOF
}

# show TODOs added in the current branch
alias todo='g diff master...HEAD | rg "^\+" | rg TODO'

# open Visual Studio Code
v() {
    if [[ "$@" = "" ]]; then
        code .
    else
        code $@
    fi
}

# log weight
w() {
    t.focus
    cd ~/repos/data
    g pp
    date "+%Y-%m-%d %H:%M,$1" >> weight.csv
    g commit -am ...
    g pp
    things-complete-task 'Zważyć się'
}

we() {
    w $*
    exit
}

# locate app
alias wh='which'

# (schedule) sleep
# read `man atrun` to enable scheduling
alias z='zzz'
zzz() {
    local cmd="tell 'System Events' to sleep"
    if [[ "$@" = "" ]]; then
        eval $cmd
    else
        echo $cmd | at $@
    fi
}

# sleep and close terminal
alias ze='zzz; exit'


#----------
#  python
#----------

# wrapped in an one-off function to lazy-load on first use
pyenv() {
    unset -f pyenv
    eval "$(pyenv init -)"
    eval "$(pyenv virtualenv-init -)"
    pyenv "$@"
}

# pip
export PIP_DOWNLOAD_CACHE=~/.pip/download-cache
export PIP_RESPECT_VIRTUALENV=true


#-------
#  bun
#-------

source ~/.bun/_bun


#---------------
#  local stuff
#---------------

[[ -f ~/.localrc ]] && source ~/.localrc
