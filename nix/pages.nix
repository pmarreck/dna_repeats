{ pkgs, self, randomz }:
let
  revision = if self ? rev && self ? revCount
    then "r${toString self.revCount}-${builtins.substring 0 6 self.rev}"
    else "Local preview";
  metadata = builtins.toJSON {
    schema = 1;
    kind = "guide";
    title = "dna-repeats";
    language = "en";
    sources = [ "README.md" "docs/img/repeats.svg" ];
    revision = self.rev or null;
    demo = "precomputed";
  };
in pkgs.runCommand "dna-repeats-pages" {
  nativeBuildInputs = [ pkgs.pandoc pkgs.librsvg pkgs.nodejs randomz ];
  FONTCONFIG_FILE = pkgs.makeFontsConf { fontDirectories = [ pkgs.dejavu_fonts ]; };
  inherit revision;
  frontmatter = builtins.replaceStrings [ "<" ] [ "\\u003c" ] metadata;
  readme = ../README.md;
  graphic = ../docs/img/repeats.svg;
  template = ../docs/pages/page.html;
  illustration = ../docs/pages/illustration.mjs;
  style = ../docs/pages/style.css;
  bootstrap = ../docs/pages/boot.js;
  javascript = "${import ../web { inherit pkgs; }}/elm.min.js";
  icon = ../docs/pages/icon.svg;
} ''
  bash ${../docs/pages/generate}
''
