# dna-repeats Pages snapshot

GitHub Pages serves only `docs/`. The source is on
[the yolo branch](https://github.com/pmarreck/dna_repeats/tree/yolo).

To refresh this branch, build `nix build .#pages -o .pages-work/site` from a clean,
tested source commit with full history. Publish only the two HTML files,
the two PNGs and the empty `.nojekyll` from that output to `docs/`.
Keep `tests/pages/run`, `tests/pages/seeded.mjs` and the nixpkgs pin in sync with the source.
Run `./test` here before committing. The source revision is in the HTML frontmatter.
