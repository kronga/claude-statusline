# Claude Code status line: model, path, git, context % and usage limits

Shows: `Opus 5.5 (high) | …/a/b/c (main +1 !2 ?3 ↑1) | session:42% | 5h:18% (14:00) | 7d:63% (Thu 09:00)`
Percentages are green <33, yellow <67, red otherwise. Requires `jq`.

## Install
```bash
cp statusline.sh ~/.claude/statusline.sh
```
Add to `~/.claude/settings.json`:
```json
"statusLine": { "type": "command", "command": "bash ~/.claude/statusline.sh" }
```
Restart Claude Code. The 5h/7d segments appear only on subscription plans that report rate limits.
