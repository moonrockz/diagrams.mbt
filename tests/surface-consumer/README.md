# Fresh surface consumers

Run `mise run test:surface-consumer` from the repository root. The script makes
temporary modules outside the workspace and removes them after each case.

- The import case imports each package that `pkgs/public-api.toml` declares and
  builds on wasm, wasm-gc, js and native.
- The Mermaid case copies `mermaid.mbt.txt`. It converts a state tree with
  caller-supplied limits and reads the result, and it changes a state label in the
  typed tree and prints the tree. It imports declared packages only and runs on the
  four targets with compiler warnings denied.
- The geometry case copies `geometry.mbt.txt`. It computes the geometry of a state
  model and checks it against a caller-supplied palette. It imports declared
  packages only and runs on the four targets with compiler warnings denied.
- The internal case imports one internal package of each module that has one. The
  build must fail with the visibility error of the compiler.
