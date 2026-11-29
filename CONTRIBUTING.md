# Contributing to Jotley

Volunteer contributions are welcome. A small bug fix, accessibility improvement, test, or documentation update is a good first PR.

1. [Fork the public repository](https://github.com/projectatomai/jotley/fork), clone your fork, and create a branch for your change. Don’t push directly to the upstream `main` branch.
2. Make one focused change and run the relevant checks below. Use sample data. Never include secrets, private records, signing credentials, or files you don’t have permission to share.
3. [Open a pull request](https://github.com/projectatomai/jotley/pulls) from your fork’s branch to this repository’s `main`. Explain what changed, why, and how you tested it. Mention anything you couldn’t test and attach screenshots if they clarify a UI change. A maintainer reviews changes before merging.

## Local checks

See the [README build instructions](README.md#build-it-yourself). Open `Jotley.xcodeproj` in Xcode 27 and pick **Jotley** (Mac) or **Jotley-iOS** (iPhone and iPad simulator). Follow the [local build and check guide](docs/PUBLIC_BUILD.md). Use synthetic or permission-cleared recordings.

Prefer testing, design, or documentation help without a PR? See the [volunteer app-support roles](https://jobley.ai/volunteer/#app-support) or [Project ATOM’s open-source app directory](https://projectatom.ai/apps#open-source).
