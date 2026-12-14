#!/usr/bin/env bash
# Statusline for Claude Code. Replaces resolved cwd with ~/<symlink> when a
# symlink under $HOME points (transitively) to the cwd.

input=$(cat)
cwd=$(echo "$input" | jq -r '.workspace.current_dir')

shorten_path() {
    local path="$1"
    local link target rel
    shopt -s nullglob dotglob
    for link in "$HOME"/*; do
        [ -L "$link" ] || continue
        target=$(realpath "$link" 2>/dev/null) || continue
        [ -n "$target" ] || continue
        if [ "$path" = "$target" ]; then
            echo "~/${link##*/}"
            return
        fi
        if [ "${path#$target/}" != "$path" ]; then
            rel="${path#$target/}"
            echo "~/${link##*/}/$rel"
            return
        fi
    done
    if [ "${path#$HOME/}" != "$path" ]; then
        echo "~/${path#$HOME/}"
    elif [ "$path" = "$HOME" ]; then
        echo "~"
    else
        echo "$path"
    fi
}

RESET=$'\033[0m'
GREEN=$'\033[38;5;120m'
PURPLE=$'\033[38;5;13m'
LIGHTBLUE=$'\033[38;5;117m'
STAGED=$'\033[0;32m'
UNSTAGED=$'\033[0;31m'
UNTRACKED=$'\033[0;33m'

get_git_indicators() {
    local status_output staged unstaged untracked indicators=""
    status_output=$(git -C "$cwd" status --porcelain 2>/dev/null)
    staged=$(printf '%s\n' "$status_output" | grep -c "^[MADRC]")
    unstaged=$(printf '%s\n' "$status_output" | grep -c "^.[MD]")
    untracked=$(printf '%s\n' "$status_output" | grep -c "^??")
    [ "$staged"    -gt 0 ] && indicators+=" ${STAGED}+${staged}${RESET}"
    [ "$unstaged"  -gt 0 ] && indicators+=" ${UNSTAGED}!${unstaged}${RESET}"
    [ "$untracked" -gt 0 ] && indicators+=" ${UNTRACKED}?${untracked}${RESET}"
    printf '%s' "$indicators"
}

get_git_behind() {
    local upstream ahead behind updown=""
    upstream=$(git -C "$cwd" rev-parse --abbrev-ref '@{u}' 2>/dev/null) || return
    [ -n "$upstream" ] || return
    read -r ahead behind < <(git -C "$cwd" rev-list --left-right --count "HEAD...$upstream" 2>/dev/null | tr -s '\t' ' ')
    [ "${behind:-0}" -gt 0 ] && updown+=" ${PURPLE}↓${behind}${RESET}"
    [ "${ahead:-0}"  -gt 0 ] && updown+=" ${PURPLE}↑${ahead}${RESET}"
    printf '%s' "$updown"
}

pct_color() {
    local pct="$1"
    local int_pct
    int_pct=$(printf '%.0f' "$pct")
    if [ "$int_pct" -lt 33 ]; then
        printf '%s' $'\033[38;5;120m'  # light green
    elif [ "$int_pct" -lt 67 ]; then
        printf '%s' $'\033[38;5;228m'  # light yellow
    else
        printf '%s' $'\033[38;5;217m'  # light red/salmon
    fi
}

keep_last_three_dirs() {
    local path="$1"
    local IFS='/'
    local -a parts
    read -ra parts <<< "${path#/}"
    if [ "${#parts[@]}" -le 3 ]; then
        echo "$path"
    else
        echo "…/${parts[*]: -3}"
    fi
}

display_cwd=$(keep_last_three_dirs "$(shorten_path "$cwd")")
branch=$(git -C "$cwd" rev-parse --abbrev-ref HEAD 2>/dev/null || echo '')
model_name=$(echo "$input" | jq -r '.model.display_name // .model.id // empty' | sed -E 's/ \([^)]\) *$//')
effort_level=$(echo "$input" | jq -r '.effort.level // empty')
session_pct=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
five_pct=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
five_reset=$(echo "$input" | jq -r '.rate_limits.five_hour.resets_at // empty')
week_pct=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')
week_reset=$(echo "$input" | jq -r '.rate_limits.seven_day.resets_at // empty')

format_reset() {
    local ts="$1"
    local fmt="$2"
    [ -n "$ts" ] || return
    [ -n "$fmt" ] || fmt='+%H:%M'
    if [[ "$ts" =~ ^[0-9]+$ ]]; then
        date -d "@$ts" "$fmt" 2>/dev/null
    else
        date -d "$ts" "$fmt" 2>/dev/null
    fi
}

if [ -n "$model_name" ]; then
    printf '%s%s%s' "$LIGHTBLUE" "$model_name" "$RESET"
    [ -n "$effort_level" ] && printf ' %s(%s)%s' "$LIGHTBLUE" "$effort_level" "$RESET"
    printf ' | '
fi

printf '%s%s%s' "$GREEN" "$display_cwd" "$RESET"

if [ -n "$branch" ]; then
    indicators=$(get_git_indicators)
    behind=$(get_git_behind)
    printf ' %s(%s%s%s%s)%s' "$PURPLE" "$branch" "$indicators" "$behind" "$PURPLE" "$RESET"
fi

print_pct_segment() {
    local label="$1"
    local pct="$2"
    local reset_ts="$3"
    local include_day="$4"
    [ -n "$pct" ] || return
    printf '%s' "$RESET"
    printf '%s' " | "
    printf '%s:' "$label"
    printf '%s' "$(pct_color "$pct")"
    printf '%.0f%%' "$pct"
    printf '%s' "$RESET"
    if [ -n "$reset_ts" ]; then
        local fmt='+%H:%M'
        [ "$include_day" = "1" ] && fmt='+%a %H:%M'
        local stamp
        stamp=$(format_reset "$reset_ts" "$fmt")
        if [ -n "$stamp" ]; then
            printf ' (%s)' "$stamp"
        fi
    fi
}

print_pct_segment "session" "$session_pct"
print_pct_segment "5h" "$five_pct" "$five_reset" 0
print_pct_segment "7d" "$week_pct" "$week_reset" 1

printf '\n'
