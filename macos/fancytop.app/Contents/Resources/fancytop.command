#!/bin/sh
# Runs the installed fancytop, so this app stays current when fancytop is upgraded.
PATH="$HOME/.cargo/bin:/opt/homebrew/bin:/etc/profiles/per-user/$USER/bin:$HOME/.nix-profile/bin:$PATH"
# Terminal's own windows start too small to show everything.
[ "$TERM_PROGRAM" != Apple_Terminal ] || printf '\033[8;50;160t'
exec fancytop
