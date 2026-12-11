== 3.0.0
* Remove `Eprun.current_version` and `Eprun.with_version` in favor of calling `Eprun::Normalizer.get` with the desired UCD version.
  - Keeping track of a current version using fiber storage was causing issues in concurrent environments like web servers, and really isn't necessary.

== 2.0.1
* Fix bug in combining mark regex.

== 2.0.0
* Removed MRI 1.8 compatibility.
* Big internal refactor, but same API.
* Support multiple versions of the Unicode Character Database (UCD), including the latest (v18.0.0).
* Switch CI from Travis to GitHub Actions.
* Simplify benchmarks
  - All the 3rd-party gems used for comparison are very old and use old versions of the UCD.
  - Now we test against Ruby's normalization implementation, which is actually also written in Ruby and was itself upstreamed from the original eprun by @duerst.

== 1.0.0
* Repo converted into gem.
* Added MRI 1.8 compatibility.
