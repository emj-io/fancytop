#!/bin/sh
# Runs the installed fancytop, so this app stays current when fancytop is upgraded.
PATH="$HOME/.cargo/bin:/opt/homebrew/bin:/etc/profiles/per-user/$USER/bin:$HOME/.nix-profile/bin:$PATH"
# Terminal's own windows start too small to show everything.
[ "$TERM_PROGRAM" != Apple_Terminal ] || printf '\033[8;50;160t'
fancytop
status=$?
# Terminal keeps the window of a finished shell by default. Close this one after a normal quit,
# unless it has other tabs.
if [ $status = 0 ] && [ "$TERM_PROGRAM" = Apple_Terminal ]; then
  # Look the window up before this shell ends, while its tty is still valid. Finished windows keep
  # their old tty name, which a new window can get again, so only match a busy one.
  window=$(osascript - "$(tty)" 2>/dev/null <<'EOF'
on run {t}
  tell application "Terminal"
    repeat with w in windows
      try
        if (count tabs of w) is 1 and tty of tab 1 of w is t and busy of tab 1 of w then return id of w
      end try
    end repeat
  end tell
end run
EOF
)
  # Closing while the shell still runs makes Terminal ask, so wait for it to end.
  [ -z "$window" ] || nohup osascript \
    -e 'on run {w}' \
    -e 'set w to w as integer' \
    -e 'tell application "Terminal"' \
    -e 'repeat 50 times' \
    -e 'delay 0.1' \
    -e 'if (count tabs of window id w) is not 1 then return' \
    -e 'if not (busy of tab 1 of window id w) then' \
    -e 'close window id w saving no' \
    -e 'return' \
    -e 'end if' \
    -e 'end repeat' \
    -e 'end tell' \
    -e 'end run' "$window" </dev/null >/dev/null 2>&1 &
fi
exit $status
