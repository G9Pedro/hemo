# hemo

Small Windows command-line tools for jobs that usually start Node, Python or PowerShell. One 2 MB
program, written in [Blood](https://github.com/anomalyco/blood).

| Command | Does | Instead of |
|---|---|---|
| `hemo edit` | Swaps exact blocks of text in files | A throwaway Python script |
| `hemo shot` | Screenshots a list of WebGL views on the graphics card | A Playwright script |
| `hemo ps` | Shows what uses the processor and memory | A PowerShell process study |
| `hemo reap` | Lists leftover processes; `hemo reap PID...` stops the ones named | Hunting in Task Manager |
| `hemo run CMD` | Runs a command whose children end with it | Running it bare |

Download `hemo.exe` from [Releases](https://github.com/G9Pedro/hemo/releases) and put it in a folder on your `PATH`.
It isn't signed, so Windows may warn before running it. Run `hemo help` for every option. This is early software,
tested on one Windows 11 PC.

## edit

```sh
hemo edit <<'E'
<<< src/app.ts
const retries = 3;
===
const retries = 5;
>>>
<<< src/old.ts
function legacy() {
<...>
}
===
>>>
E
```

It prints one line per change, such as `src/app.ts:12 -1 +1`.

- The old text must be in the file exactly once. If any block doesn't match, no file is written, and the message
  says which line is missing or where the repeats are.
- `<...>` alone on a line stands for any lines between, so a long block needn't be repeated. It ends at the
  first place where the text below it matches whole lines, so check the count of removed lines.
- An empty new part deletes the old text.
- Files keep their own line endings, and `/c/...` paths from Git Bash work.
- If the text itself has a line of `===` or `>>>`, use longer marks: `<<<<`, `====`, `>>>>`.

## shot

`shot` reads a JSON list (`scripts/captures.json`, or `--shots FILE`):

```json
[{ "name": "overview", "query": "view=top", "size": [1440, 900], "press": ["Labels"] }]
```

It opens `URL/?QUERY&still=1`, presses the named buttons, then saves `overview.png` and a `report.json` with load
time, requests, bytes and page errors. It expects the page to follow a small contract:

- An element with the class `twin` has `data-phase` set to `ready` or `failed` when loading ends.
- The same element may have `data-stats`, any JSON, which is copied into the report.
- `still=1` should freeze motion, so that pictures repeat.

The browser is `--browser`, then `CHROMIUM_PATH`, then Playwright's newest Chromium, then installed Chrome.
Pictures drawn by the graphics card differ slightly from software-drawn ones. `--render cpu` matches those, at
their much higher processor cost.

## Measured

On a Ryzen 9 5900X with an RTX 3070, against the scripts each command replaced:

| Job | Before | After |
|---|---|---|
| Repeat screenshot of a 3D scene, processor time | 155 s | 5 s |
| First screenshot with an empty browser profile, processor time | 292 s | 52 s |
| Peak memory with the browser | 1547 MB | 1538 MB |
| Memory of the script driving the browser | 207 MB | 4.5 MB |
| Process study, processor time | about 2 s | 0.17 s |
| One text edit, start to finish | 89 ms | 33 ms |

Most of the screenshot saving comes from drawing on the graphics card instead of the processor. Playwright can do
that too, with the right browser flags. Peak memory barely changes because it belongs to Chrome and the page: about
340 MB for Chrome with an empty page, and the rest for the scene's own textures and shadow maps.

## Limits

- `run` can't hold Microsoft Store programs, such as the Store's `pwsh`. It prints a warning when that happens.
- `reap` leaves out `bash`, `sh` and `git`, because Git Bash makes live ones look abandoned. A server you started on
  purpose and whose terminal has closed is listed, so read the command before stopping it.
- It needs a 64-bit processor with AVX2.

## Building

The Windows program is cross-built on Linux. With `blood` 0.0.19, `clang` and `lld-link` on `PATH`:

```sh
tools/check.sh    # type check, tests, lint, then build/hemo.exe
```

`tools/remote.sh` is an optional helper for editing on Windows and building on your own Linux machine over ssh.

## License

[MIT](LICENSE)
