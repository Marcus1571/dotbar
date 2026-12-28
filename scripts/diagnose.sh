#!/bin/bash
# Collects what is needed to find out why dotbar shows "No hidden icons" on someone's Mac, prints it and copies it
# to the clipboard. Restarts dotbar once for a fresh reading; changes nothing else, needs no password, sends nothing.
# Leaves out icon titles, account name and display names, so the report can be pasted into a chat.
# Run: curl -fsSL https://raw.githubusercontent.com/Marcus1571/dotbar/main/scripts/diagnose.sh | bash
set -uo pipefail

LOG=/tmp/dotbar.log
ID=local.dotbar

# Whitelist: these log lines carry no icon titles or app names.
safe_lines() { grep -E ' (launch: |layout access|refresh trusted=|scan \(|chevron: )' | cut -c1-220; }
app_of_pid() { ps -p "$1" -o comm= | sed 's|/Contents/MacOS/.*||'; }
plist() { /usr/libexec/PlistBuddy -c "Print :$2" "$1/Contents/Info.plist" 2>/dev/null || echo "?"; }

verdict() {   # $1: dotbar's log lines since the restart
  local trusted scan
  trusted=$(echo "$1" | grep -o 'trusted=[a-z]*' | tail -1)
  scan=$(echo "$1" | grep ' scan (' | tail -1)
  case "$trusted/$scan" in
    trusted=false/*) echo "VERDICT: PERMISSION MISSING. dotbar is not allowed to read the menu bar." ;;
    trusted=true/*skipped*) echo "VERDICT: PERMISSION OK, BUT THE MENU BAR READS EMPTY. dotbar bug, or a full-screen app was in front." ;;
    trusted=true/*" hidden=0 "*) echo "VERDICT: PERMISSION OK, icons read, none counted as hidden." ;;
    trusted=true/*" hidden="*) echo "VERDICT: WORKS after the restart, hidden icons found." ;;
    *) echo "VERDICT: UNCLEAR, dotbar wrote no fresh reading (did it start?)." ;;
  esac
}

report() {
  local pids app="" before=0 total fresh="" others i p
  pids=$(pgrep -x dotbar)
  for p in $pids; do app=$(app_of_pid "$p"); done
  [ -n "$app" ] || for p in /Applications/dotbar.app "$HOME/Applications/dotbar.app"; do [ -d "$p" ] && app=$p && break; done

  echo "=== dotbar report $(date '+%F %T') ==="
  echo "macOS $(sw_vers -productVersion) ($(sw_vers -buildVersion)), $(uname -m), language $(defaults read -g AppleLocale 2>/dev/null)"
  echo "MenuBarAgent running: $(pgrep -x MenuBarAgent >/dev/null && echo yes || echo NO)"
  echo "displays:"
  system_profiler SPDisplaysDataType 2>/dev/null | grep -E 'Resolution:|UI Looks like:|Main Display:|Mirror:|Connection Type:' | sed 's/^ */  /'
  others=$(ps -axo comm= | sed 's|.*/||' | grep -iE '^(Bartender.*|Ice|Thaw|Hidden Bar|Barbee|Vanilla|Dozer)$' | sort -u | paste -sd, -)
  echo "other menu-bar managers: ${others:-none}"

  echo "--- copies"
  { [ -n "$app" ] && echo "$app"; mdfind "kMDItemCFBundleIdentifier == '$ID'" 2>/dev/null
    ls -d /Applications/dotbar.app "$HOME/Applications/dotbar.app" /Volumes/dotbar*/dotbar.app 2>/dev/null
  } | sort -u | while read -r p; do
    [ -d "$p" ] || continue
    echo "$p: version $(plist "$p" CFBundleShortVersionString), $(codesign -dv "$p" 2>&1 | grep TeamIdentifier), signature $(codesign --verify "$p" 2>/dev/null && echo ok || echo BROKEN)"
  done
  echo "running: ${pids:+$(echo $pids) from $app}"

  echo "--- log before restart"
  [ -f "$LOG" ] && { safe_lines < "$LOG" | tail -12; before=$(wc -l < "$LOG"); }

  if [ -z "$app" ]; then echo "VERDICT: dotbar is not installed or not running."; return; fi
  pkill -x dotbar; sleep 2
  open "$app"
  for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
    sleep 1
    [ -f "$LOG" ] || continue
    total=$(wc -l < "$LOG")
    [ "$total" -lt "$before" ] && before=0   # dotbar resets its log past 1 MB
    fresh=$(tail -n +"$((before + 1))" "$LOG")
    echo "$fresh" | grep -q ' scan (' && break
  done
  sleep 3
  fresh=$(tail -n +"$((before + 1))" "$LOG" 2>/dev/null)
  echo "--- log after restart"
  echo "$fresh" | safe_lines | head -20

  echo "--- macOS permission log (last 2 minutes)"
  /usr/bin/log show --last 2m --style compact --predicate "subsystem == 'com.apple.TCC' AND eventMessage CONTAINS '$ID'" 2>/dev/null |
    grep -E 'kTCCServiceAccessibility|code requirement|authValue' | cut -c1-300 | tail -8

  echo "---"
  verdict "$fresh"
}

main() {
  echo "Checking dotbar, about 30 seconds. dotbar will restart once..."
  local out
  out=$(report 2>&1 | sed "s|$HOME|~|g; s|/Users/[^/ ]*|/Users/...|g")
  printf '\n%s\n\n' "$out"
  if printf '%s\n' "$out" | pbcopy; then echo ">>> Copied. Open Telegram and paste (Cmd+V)."
  else echo ">>> Select the text above, copy it and paste it into Telegram."; fi
}

main </dev/null   # everything is parsed before it runs, so curl | bash is safe
