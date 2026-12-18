# Couchmis releases

[GitHub Releases](https://github.com/Akhu/Couchmis/releases) lists all Couchmis downloads and release notes.

## Publish a prerelease

Create a new version tag on a commit containing the Couchmis prerelease workflow,
usually on `main` or `dev`. Check the commit you want to ship before tagging it.

```sh
git tag -a v0.7.0-beta.2 -m "Couchmis 0.7.0 Beta 2"
git push origin refs/tags/v0.7.0-beta.2
```

Push one tag at a time. Use `vX.Y.Z` or `vX.Y.Z-beta.N`. The leading `v` is optional.
Even a plain version such as `v0.7.1` creates a **prerelease**. The tag determines
download names. The version shown inside the app still comes from `app/version.txt`.

[GitHub Actions](https://github.com/Akhu/Couchmis/actions/workflows/prerelease.yml)
builds and tests the three platforms in parallel. The hosted Mac runner uses an
ad hoc signature without Apple notarization. Gatekeeper may block the DMG.
Windows builds are unsigned. The signed, notarized Mac package from Beta 1
remains available below.

Once all jobs pass, the workflow creates a draft, compares the four uploaded
files with the local SHA-256 digests and publishes it as a prerelease. It checks
that the tag still points to the original commit. It never replaces an existing
release. If an upload failed, inspect the draft and remove only the incomplete
draft before retrying the failed job. Keep the tag in place.

To test all builds without publishing, run **Couchmis prerelease → Run workflow**
in GitHub Actions. Download `prerelease-assets` from the completed run.
Manual runs never create tags or releases.

## [0.7.0 Beta 1](https://github.com/Akhu/Couchmis/releases/tag/v0.7.0-beta.1)

Stream from an Apollo gaming PC to an Apple Silicon Mac, a Windows x64 handheld or a Steam Deck.
The TV profile requests 4K at 60 fps. Adjust the resolution, frame rate and bitrate in **Settings → Couch Mode**.

See the [installation instructions and setup diagrams](README.md#downloads) for each device.
The release includes SHA-256 checksums for all three downloads.

The [upstream Vibemis timeline](https://github.com/navyas321/vibemis/blob/releases-index/RELEASES.md) covers the original project.
