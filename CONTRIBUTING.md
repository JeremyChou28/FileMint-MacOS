# Contributing to FileMint

Thanks for helping improve FileMint. Bug fixes, focused features, tests, and documentation changes are all welcome.

## Before You Start

- Search existing issues and pull requests to avoid duplicate work.
- Open a feature request before making a large behavior or UI change.
- Keep changes focused on one problem.
- Never include signing certificates, provisioning profiles, local Xcode user data, or personal folder paths.

## Development Setup

You need macOS 13 or later, Xcode 16 or a compatible newer version, and Git.

```sh
git clone https://github.com/JeremyChou28/FileMint-MacOS.git
cd FileMint-MacOS
make verify
open FileMint.xcodeproj
```

The unsigned command-line build verifies compilation. To run the app and Finder extension, select your own Apple Development Team for both Xcode targets and use unique bundle identifiers.

## Project Boundaries

- Shared file behavior belongs in `Sources/FileMintCore` and should remain testable without launching the app.
- Main app UI and URL handling belong in `FileMintApp`.
- Finder context menu integration belongs in `FileMintFinderExtension`.
- Office output changes must preserve valid ZIP and Office Open XML structures.
- App Sandbox and privacy manifest changes require extra review because they affect distribution and user trust.

## Tests

Run the full suite before opening a pull request:

```sh
make verify
```

Add or update tests when changing filename rules, templates, conflict handling, configuration synchronization, folder access, or Office document generation. Finder and permission changes should also include manual test notes in the pull request.

## Pull Requests

- Explain the user-visible problem and the chosen solution.
- Link the related issue when one exists.
- Include screenshots for UI changes.
- List the macOS version and hardware architecture used for manual testing.
- Keep generated build products out of the commit.

By contributing, you agree that your contribution is licensed under the repository's MIT License.
