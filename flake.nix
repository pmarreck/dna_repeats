{
  description = "Check the generated dna-repeats Pages snapshot";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  outputs = { self, nixpkgs }: {
    checks = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ]
      (system: let pkgs = nixpkgs.legacyPackages.${system}; in {
        pages = pkgs.runCommand "dna-repeats-published-pages-tests" {
          nativeBuildInputs = [ pkgs.jq pkgs.nodejs ];
        } ''
          bash ${./tests/pages/run} ${./docs}
          node ${./tests/pages/seeded.mjs} ${./docs}/README.html
          grep -Eq '"revision":"[a-f0-9]{40}"' ${./docs}/README.html
          touch $out
        '';
      });
  };
}
