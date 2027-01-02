#!/bin/sh
# Runs the installed fancytop, so this app stays current when fancytop is upgraded.
PATH="$HOME/.cargo/bin:/opt/homebrew/bin:/etc/profiles/per-user/$USER/bin:$HOME/.nix-profile/bin:$PATH"
# Terminal's own windows start too small to show everything.
[ "$TERM_PROGRAM" != Apple_Terminal ] || printf '\033[8;50;160t'
fancytop || exit
# Terminal keeps a window open after its program ends. Close this one after a normal quit, unless it has other
# tabs. That has to wait until this shell has ended too, or Terminal asks first.
[ "$TERM_PROGRAM" = Apple_Terminal ] || exit 0
nohup osascript - "$(tty)" >/dev/null 2>&1 <<'EOF' &
on run {t}
    tell application "Terminal"
        set found to missing value
        repeat with w in windows
            try
                if (count tabs of w) is 1 and tty of tab 1 of w is t then set found to id of w
            end try
        end repeat
        if found is missing value then return
        repeat 50 times
            delay 0.1
            if (count tabs of window id found) is not 1 then return
            if not busy of tab 1 of window id found then
                close window id found saving no
                return
            end if
        end repeat
    end tell
end run
EOF
