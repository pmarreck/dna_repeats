# dna-repeats

Find repeated stretches of DNA and see exactly where each copy starts.
The **dna-repeats** CLI reports repeat families and CRISPR arrays as text or JSON.
One [benchmark run](#benchmark) covered 30 genomes in 0.56 seconds.

![Three highlighted GTA blocks with two letters in the first gap and four in the second.](docs/img/repeats.svg)

[Explore the example](https://pmarreck.github.io/dna_repeats/README.html) to inspect 14 copies hidden in 65,536 fictional letters.

`GTACCGTATGACGTA` has copies at offsets **0**, **5**, and **12**.
Family offsets start at zero. The highlights are precomputed for this illustration.

## Quick start

With [Nix](https://nixos.org/download/) and flakes enabled, open the command reference.

```sh
nix run github:pmarreck/dna_repeats -- --help
```

From a checkout, run `./build` and then `./result/bin/dna-repeats --help`.
See the [CLI reference](docs/reference.md#usage) for output columns and
[limitations](docs/reference.md#limits).

## Benchmark

On held-out set 3, dna-repeats found **68 of 73** curated arrays across 30 genomes.
The [scoreboard log](https://github.com/pmarreck/dna_repeats/tree/13cb5b477cdffb646c3b7c4750e4a5027d5b8f40/bench)
records a run at [`1d0dcca`](https://github.com/pmarreck/dna_repeats/commit/1d0dcca5df2a65573fbef376cce7dfa3d53847e4)
on an AMD Threadripper 3990X with 128 hardware threads.
Summed wall time was 0.56 seconds at the default thread count and 3.78 seconds
on one thread. These are observations from one machine. See the
[scoring criteria and comparison runs](docs/reference.md#benchmark-details).

## Development

Run `./test` for the full suite. Build the standalone example with
`nix build .#pages -o .pages-work/site` and open `.pages-work/site/README.html`.
The page works offline and accepts no sequence input. Seed 42 drives a single
`randomz` stream at build time. Elm lets you inspect any offset. The maps and
copy links also work with scripting disabled.

Before publishing, check the optimized page in Chromium with
`node tests/pages/browser.mjs .pages-work/site/README.html`. Pass the published
URL to the same command after deployment. Screenshots stay in `.pages-work/`.

[Project history](docs/reference.md#who-built-this) · [MIT license](LICENSE)
