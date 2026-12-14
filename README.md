# Claude Code status line: model, path, git, context % and usage limits

```
Opus 5.5 (high) | …/a/b/c (main +1 !2 ?3 ↑1) | session:42% | 5h:18% (14:00) | 7d:63% (Thu 09:00)
```

## Segments

| Segment | Meaning |
|---|---|
| `Opus 5.5 (high)` | Model and effort level |
| `…/a/b/c` | Current directory, last three folders. A symlink in `$HOME` that points to it is shown as `~/<link>` |
| `(main …)` | Git branch. `+N` staged, `!N` unstaged, `?N` untracked files; `↑N` / `↓N` commits ahead of / behind upstream |
| `session:42%` | Share of the context window in use |
| `5h:18% (14:00)` | Usage against the 5-hour limit, and when it resets |
| `7d:63% (Thu 09:00)` | Usage against the 7-day limit, and when it resets |

Percentages are green below 33%, yellow below 67%, red otherwise. The 5h/7d segments appear only on subscription plans that report usage limits.

## Install

Requires `jq`.

```bash
git clone https://github.com/kronga/claude-statusline.git
cp claude-statusline/statusline.sh ~/.claude/statusline.sh
```

Add to `~/.claude/settings.json`:

```json
"statusLine": { "type": "command", "command": "bash ~/.claude/statusline.sh" }
```

Restart Claude Code.
