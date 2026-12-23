# Changesets

A change that players would notice comes with a file in this folder that says what it is. Write it by hand, under any name ending in `.md`:

```markdown
---
"crime-empire": minor
---

What changed, for the people who play it.
```

`patch` is for fixes, `minor` for new things or anything that now works differently, and `major` for a change that breaks something, such as saves whose empire is lost. While the version is 0.x, use `minor` for those too: a `major` makes it 1.0.0.

Tests, tools and documents that change nothing in play get no file.

The release workflow gathers the waiting files into the pull request **Version Crime Empire**; merging that one makes the release.
