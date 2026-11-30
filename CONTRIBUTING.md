# Contributing

Thank you for wanting to help. Bug reports, ideas and pull requests are all welcome here.

## How this repository works

This repository is a published copy. The work happens in a private repository, and each release is copied here as
one commit, "Sync from Silent Spice, <date>". So a pull request here is not merged here. Instead:

1. Open an issue or a pull request on this repository.
2. If the change is accepted, it is applied by hand to the private repository, with you credited in that commit
   (a `Co-authored-by:` line with the name and email from your commit, and your `Signed-off-by:` line).
3. It comes back out here with the next sync. The sync commit carries those `Co-authored-by:` and `Signed-off-by:`
   lines, so your credit shows here too. The pull request is then closed with a note that says so.

## Sign your commits (DCO)

Every commit in a pull request needs a Developer Certificate of Origin sign-off (https://developercertificate.org/):
a line at the end of the commit message saying you wrote the change, or otherwise have the right to submit it under
this project's licence. Git adds it for you with `git commit -s`. There is no contributor licence agreement: what
comes in under the MIT License goes out under the MIT License.

## Before you open a pull request

- Run `swift test`, and add a test for any change in behaviour.
- Keep to the classic Netrek rules and protocol, so every client can play.
- Nothing in `Sources/NetrekServerLib` or `Tests/NetrekServerLibTests` may name a mission type; a game that is not
  the classic one goes through `GameDirector`.

## Reporting a security problem

Please don't open a public issue. Use GitHub's private vulnerability reporting on this repository.
