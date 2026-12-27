# Releasing HeyBuds

Use Apple silicon, Swift 6.4 and the macOS 27 SDK. The modern app requires macOS 26 or later. HeyBuds Classic runs on macOS 13–15 on Apple silicon and Intel. Build Classic from its own branch.

Keep `AppIdentity.version`, `CFBundleShortVersionString` in `scripts/build.sh`, the changelog and the setup marker below aligned. Increase `CFBundleVersion` for every release. The build script explicitly records the active SDK version when linking, so the deployment target does not change the default interface behavior on newer systems.

```sh
python3 scripts/audit-source.py
python3 scripts/test-disk-image.py
python3 scripts/test-release-images.py
swift test --no-parallel
bash scripts/build.sh
python3 scripts/audit-app.py
python3 scripts/package-source.py --require-binaries
```

Use Xcode 27 to compile `scripts/icons/HeyBuds.icon` for distribution. CI requires the layered asset catalog and matching static ICNS. Check the default, dark and mono appearances in Icon Composer for both macOS 26 and 27. Command Line Tools alone can render a static development icon. To regenerate the README artwork, run `swift scripts/make-icon.swift .build/HeyBuds.iconset --export docs/HeyBuds.png`. The template symbol in the menu bar is independent.

## Release assets and setup

Upload only `HeyBuds-arm64.dmg` for `v2.0.3` (build 2003). Keep the [Classic 1.0 universal image](https://github.com/HeySound/HeyBuds/releases/download/v2.0/HeyBudsClassic-universal.dmg) on the original shared release. Its source tag is `classic-v1.0` and its build is 32. Preserve all older downloads and tags.

Link the [independent Helper release page](https://github.com/HeySound/HeySound-Helper/releases/latest) in the app, both READMEs and release notes. Include the full HeyBuds download URL in the release notes. HeySound Helper 1.0 checks for HeyBuds 2.0 build 2000 and rejects other versions. Until a matching Helper ships, explain this in both languages. Keep existing local profiles and the setup protocol version intact.

Include exactly one machine-readable line in the GitHub release body. It selects a profile compiled into Helper. Confirm compatibility with the independently maintained Helper and feedback receiver before announcing support. Never embed commands, external configuration URLs or device data in the marker.

```text
<!-- heysound:v1 {"product":"heybuds","version":"2.0.3","build":2003,"config":"buds-v1","asset":"HeyBuds-arm64.dmg"} -->
```

Stage the exact distribution image in its own directory. Set `STAGE` to that directory and keep draft notes in its `notes` subdirectory. Use the README drafts that contain the final download links. For Sparkle, write Chinese bullets first, leave a blank line, then write the English bullets.

```sh
python3 scripts/release_images.py "$STAGE" --notes "$STAGE/notes/RELEASE.md" \
  --readme README.md --readme README_EN.md
python3 scripts/prepare-update.py --archive "$STAGE/HeyBuds-arm64.dmg" \
  --notes-file "$STAGE/notes/modern.txt" --preview "$STAGE/notes/preview.xml"
```

## Signed updates

Both editions use the same bundle identifier, update key and HTTPS feed. Sparkle verifies the feed and each archive with Ed25519 before extraction. The user starts update checks. Automatic checks, automatic installation and system-profile reporting are disabled by default.

Forks must use their own feed and signing key. Initialize a new signing account once with Sparkle's `bin/generate_keys --account HeyBuds-updates` and embed only its public key in `scripts/build.sh`. Keep the private key in the login Keychain, outside Git and archives.

Review both languages, system ranges, architectures and download links in the unsigned preview. Verify that the entire Classic item remains unchanged. Repeat the preview command without `--preview` and its path to sign the modern archive and the feed. Keep the image unchanged. Pass `--previous-feed` to use a separately fetched signed feed. To update Classic alone use `--classic-only --classic-archive IMAGE --notes-file NOTES`.

Classic uses builds 32 through 999 from macOS 13.0 to 15.99.99 without an architecture restriction. Modern builds start at 1000 and require macOS 26 or later and [arm64 hardware](https://sparkle-project.org/documentation/publishing/#minimum-system-version-requirements). Verify each archive with `scripts/verify-update.swift` using `build:32` or `build:2003`. A new build with the same display version needs a distinct tag and `--release-tag`. Helper compatibility must be verified separately for such a tag.

## Publication and checks

Publish the matching source tag and image as Latest. Verify the public asset against the staged bytes before publishing the signed feed and README links. Confirm that the original owner and organization raw feed URLs serve the same signed file. Keep the former repository address available for redirects.

On modern Macs, run the workflow with `release_tag=v2.0.3` and `check_update_from=v2.0.2` to check the previous release and upgrades from Classic after moving to macOS 26 or later. Repeat with `check_update_from=v2.0` to include the pre-transfer `v1.4.2` client. Each client uses its own Sparkle framework and feed address.

Use `release_tag=classic-v1.0` and `check_update_from=0.6.9` for Classic. The unchanged 0.6.8 build 31 DMG remains at GitHub release `0.6.9` with source tag `v0.6.8-build31`. The Classic route runs the original universal Sparkle framework in a native test host on Apple silicon and Intel. The old app itself was arm64-only. Intel users install Classic manually the first time. Check older macOS versions and physical Bluetooth devices independently.

For a prerelease, use a distinct version and increase the build number. Keep the signed feed on the stable release. Publish the matching tag and DMG with `gh release create --prerelease --latest=false`. Prerelease installations receive a future stable release when its build number is higher.

GitHub provides source ZIP and tarball downloads for the tag. Keep verification archives, manifests and checksums under `releases/` out of the public release. Release notes describe user-visible changes. Keep test counts, audit results, local paths and signing details private. The workflow archives the image and source package without publishing a release or accessing the signing key.

The source package includes pinned dependency metadata and required licenses. Local instructions, backups, captures, signing material and temporary previews are excluded. `audit-app.py` checks bundled files, the pinned Sparkle framework, relative symlinks, catalog equivalence and disk-image contents.
