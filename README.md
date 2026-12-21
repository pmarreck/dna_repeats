# dna-repeats

Find repeated stretches of DNA and see exactly where each copy starts.
The **dna-repeats** CLI reports repeat families and CRISPR arrays as text or JSON.
In a [30-genome benchmark](#benchmark), **dna-repeats took 0.56 seconds** with
its default settings and **3.78 seconds** on one thread. MinCED took 15.56 seconds
and PILER-CR took 24.57 seconds, both on one thread.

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

All three tools scanned the same 30 genomes in held-out set 3.
At both thread settings, dna-repeats found **68 of 73** curated CRISPR arrays,
one more than MinCED and five more than PILER-CR.

| Tool | Total wall time | Arrays found |
|:-----|----------------:|-------------:|
| **dna-repeats** (default) | **0.56 s** | **68 of 73** |
| **dna-repeats** (one thread) | **3.78 s** | **68 of 73** |
| MinCED 0.4.2 | 15.56 s | 67 of 73 |
| PILER-CR 1.06 | 24.57 s | 63 of 73 |

The [scoreboard log](https://github.com/pmarreck/dna_repeats/tree/13cb5b477cdffb646c3b7c4750e4a5027d5b8f40/bench)
records this run at [`1d0dcca`](https://github.com/pmarreck/dna_repeats/commit/1d0dcca5df2a65573fbef376cce7dfa3d53847e4)
on an AMD Threadripper 3990X. The default allowed up to 128 hardware threads.
MinCED and PILER-CR each used one thread. Times sum the 30 runs per tool.
See the [scoring criteria and separate benchmark runs](docs/reference.md#benchmark-details).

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
