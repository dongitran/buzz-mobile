# Web prototype

A web copy of the app for looking at UI changes on a phone before they ship, at <https://prototype.laidon.buzz>.
Everybody may open it, so keep the people and messages made up. It is the real app: its screens, theme and navigation,
with an in-memory relay instead of a server.

## Show a change

```bash
git switch -c my-change master            # change the UI, commit
git push -f origin my-change:prototype    # about two minutes later the address shows it
```

The branch `prototype` only says what is on show, so push over it freely. When the change is approved, open a pull
request of the same branch against `master`: the same commits become the app.

The run shows under Actions as "Prototype", and it is green only when the address serves this commit. A newer push
cancels the run before it.

## What is where

| File | What it is |
| -- | -- |
| `lib/demo_data.dart` | People, channels and messages of the prototype. Change them freely |
| `lib/main.dart` | Starts the app with the fake relay, the Android design and a signed-in user |
| `lib/web/` | What a browser has instead of the app's native code |
| `prepare.py` | Copies the above into `lib/` of a throwaway checkout and swaps the native imports |
| `index.html` | The page the app starts in |
| `../.github/workflows/prototype.yml` | Builds and sends the result to the server |

Nothing here is part of the Android app, and changing only `prototype/` does not run the app's workflow. The analyzer
skips this folder (`analysis_options.yaml`), because its imports resolve only after `prepare.py`.

## When the author's app changes

`prepare.py` names what no longer matches. A new native dependency that it does not know shows as a compile error of
dart2js.

## Build it on your own computer

In a copy of the repository, because `prepare.py` rewrites files of the app:

```bash
flutter pub get --enforce-lockfile
flutter create --platforms=web --project-name buzz .
python3 -I prototype/prepare.py .
flutter build web -t lib/prototype/main.dart --no-wasm-dry-run
python3 -m http.server --directory build/web 8765
```

## What it cannot show

The web is not a phone: scrolling, the keyboard, haptics, camera, voice and push behave differently or not at all.
Judge layout, colour and wording here, and try the APK before a release. Messages you send stay in your browser tab.

## The server

The service is in the private repository `nuc2-infra`, module `prototype`. The secrets `PROTOTYPE_SSH_*` are in the
environment `prototype` of this repository and come from `bootstrap/prototype-access.sh` there. The key in them can
only replace the files of the prototype.
