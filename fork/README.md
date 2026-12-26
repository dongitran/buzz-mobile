# Buzz Fork for Android

An unofficial Android build of [block/buzz-mobile](https://github.com/block/buzz-mobile), not made or supported by Block. The
code of the app is the author's. This fork adds only what builds, signs and publishes it as an app of its own:

| File | What it does |
| -- | -- |
| `.github/workflows/fork-android.yml` | Tests, builds, signs and publishes |
| `fork/android/build.json` | Settings compiled into the app: accounts and communities of the public Builderlab |
| `fork/android/identity.init.gradle` | Package name `xyz.goodjob.buzz` and the name on the home screen |
| `fork/android/smoke-test.sh` | Opens the finished app on a phone or emulator |
| `fork/android/sign.sh` | Signs the app, after checking that it is the right one |

## Install

Open [the latest release](https://github.com/dongitran/buzz-mobile/releases/latest) on the phone and tap the APK. It needs
Android 10 or later and a 64-bit ARM chip. The official app can stay installed.
[Obtainium](https://github.com/ImranR98/Obtainium) can watch the releases and offer updates.

To check that the APK comes from this workflow and was not changed since:

```bash
gh attestation verify buzz-fork-*.apk --repo dongitran/buzz-mobile
```

During 2027 Google begins to
[check who makes an app](https://developer.android.com/developer-verification/guides) in every country, also when it does not
come from a store. The package and its key are registered there with a free account for
[limited distribution](https://developer.android.com/developer-verification/guides/limited-distribution), so the owner has to
authorize every phone once, up to 50 of them.

What differs from the official app:

- No push notifications. They need a Firebase project and a push gateway of one's own; Block's gateway serves only its own app.
- With both apps installed, Android may ask which one to open for a `buzz://` link and at the end of a sign-in.

## Get the author's changes

`main` is an untouched copy of the author's branch. `master` is `main` plus the files above. Because no file of the author is
changed, nothing can conflict, whatever the author does with their own workflow.

Choose the branch `master` on GitHub, then **Sync fork** > **Update branch**. Or:

```bash
gh api -X POST repos/dongitran/buzz-mobile/merge-upstream -f branch=master
```

That is a push to `master`, so a new version comes out by itself if all tests pass. The author's workflow `CI` is disabled in
the settings of this repository and stays so.

A change to the app itself belongs in a branch with a pull request to `master`. It can conflict with later changes of the
author. New files cannot, and [extensions](../docs/adr/0009-build-time-extensions.md) add whole pages to the app with only one
changed file.

## How a change becomes a release

```
version ─┬─ check, test ────┬─ sign ── publish
         └─ build ── try ───┘
```

A pull request stops before `sign`. Only the branch `master` can use the environment `android-release`, which holds the key, and
only `sign` asks for it: no plugin or library of the build ever runs next to the key.

A version is `1.17.0.1064`: the author's newest version in the history, then the number of commits on `master`. Android compares
only the last number, which may never go down. So do not rewrite the history of `master`; the workflow stops if it was.

If a job has failed for no reason of ours, such as a download, **Re-run failed jobs** continues from there.

## The key

Android installs an update only if it is signed with the same key as the installed app. If the key is lost, every phone has to
remove the app and install it again. The secrets `KEYSTORE_BASE64` and `KEYSTORE_PASSWORD` cannot be read back, so the owner
keeps copies elsewhere. `sign.sh` knows the certificate and refuses every other key:

```
29:CC:69:F8:A2:FC:49:24:0A:D4:28:40:5B:55:1B:A9:1F:25:85:5D:FD:EA:89:46:15:11:AA:77:4C:97:7B:78
```
