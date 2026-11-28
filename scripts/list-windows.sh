#!/bin/bash
# Read-only: list normal windows with their minimized (HIDDEN) state.
for w in $(xprop -root _NET_CLIENT_LIST | sed 's/.*# //; s/,//g'); do
  type=$(xprop -id "$w" _NET_WM_WINDOW_TYPE 2>/dev/null | grep -o 'NORMAL\|DIALOG' | head -1)
  [ -n "$type" ] || continue
  name=$(xprop -id "$w" _NET_WM_NAME 2>/dev/null | sed 's/.*= //')
  state=$(xprop -id "$w" _NET_WM_STATE 2>/dev/null | grep -o 'HIDDEN' || echo visible)
  echo "$w  $state  $name"
done
echo "LIST DONE"
