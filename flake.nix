{
	description = "Gap-constrained DNA repeat-family finder built on PCRE2 capture history";
	inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
	inputs.random.url = "github:pmarreck/random/025671ff4b83820885a1c26bf417e5e8739686c0";
	outputs = { self, nixpkgs, random }:
		let
			systems = [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ];
			forSystems = nixpkgs.lib.genAttrs systems;
			# mode: "build" (ReleaseFast package), "debug" (Debug build), "test" (zig build test in Debug) or "cross" (every release target).
			crossTargets = [ "x86_64-linux-musl" "aarch64-linux-musl" "aarch64-macos" "x86_64-windows-gnu" "aarch64-windows-gnu" ];
			package = system: mode:
				let
					pkgs = nixpkgs.legacyPackages.${system};
					# Fixed-output fetch of the whole Zig dependency tree (the pcre2 fork, pinned by commit).
					zigDeps = pkgs.stdenv.mkDerivation {
						pname = "dna-repeats-zig-deps";
						version = "0.1.0";
						src = self;
						nativeBuildInputs = [ pkgs.zig pkgs.git pkgs.cacert ];
						outputHashMode = "recursive";
						outputHashAlgo = "sha256";
						outputHash = "sha256-KgwuZxL3Y6ahiD/qCIlc1jS/jvdjYsZw8m4cSe5S948=";
						dontConfigure = true;
						dontFixup = true;
						buildPhase = ''
							export HOME=$TMPDIR
							export ZIG_GLOBAL_CACHE_DIR=$TMPDIR/zig-fetch
							export SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt
							export GIT_SSL_CAINFO=$SSL_CERT_FILE
							zig build --fetch=all
						'';
						installPhase = ''
							mkdir -p $out
							cp -r "$ZIG_GLOBAL_CACHE_DIR/p" $out/p
						'';
					};
				in pkgs.stdenv.mkDerivation {
					pname = "dna-repeats${if mode == "build" then "" else "-" + mode}";
					version = "0.1.0";
					src = self;
					strictDeps = true;
					nativeBuildInputs = [ pkgs.zig ];
					dontConfigure = true;
					dontFixup = mode != "build" && mode != "debug";
					buildPhase = ''
						runHook preBuild
						export HOME=$TMPDIR
						export ZIG_GLOBAL_CACHE_DIR=$TMPDIR/zig-cache
						mkdir -p "$ZIG_GLOBAL_CACHE_DIR"
						cp -r ${zigDeps}/p "$ZIG_GLOBAL_CACHE_DIR/"
						chmod -R u+w "$ZIG_GLOBAL_CACHE_DIR"
						${{
							# Correctness runs in Debug (all safety checks, leak-checking allocator); benchmarks use ReleaseFast.
							test = "zig build test -Doptimize=Debug --summary all";
							build = "zig build -Doptimize=ReleaseFast --prefix $out";
							debug = "zig build -Doptimize=Debug --prefix $out";
							cross = nixpkgs.lib.concatMapStringsSep "\n" (t: "zig build -Doptimize=ReleaseFast -Dtarget=${t} --prefix $out/${t}") crossTargets;
						}.${mode}}
						runHook postBuild
					'';
					installPhase = if mode == "test" then "mkdir -p $out; touch $out/passed" else "true";
				};
			opponents = system: import ./nix/opponents.nix { pkgs = nixpkgs.legacyPackages.${system}; };
			benchdata = system: import ./nix/benchdata.nix { pkgs = nixpkgs.legacyPackages.${system}; };
		in {
			packages = forSystems (system: {
				default = package system "build";
				pages = import ./nix/pages.nix { pkgs = nixpkgs.legacyPackages.${system}; inherit self; randomz = random.packages.${system}.random-zig; };
			} // opponents system // benchdata system);
			checks = forSystems (system: {
				elm = import ./web/checks.nix { pkgs = nixpkgs.legacyPackages.${system}; };
				pages = nixpkgs.legacyPackages.${system}.runCommand "dna-repeats-pages-tests" {
					nativeBuildInputs = with nixpkgs.legacyPackages.${system}; [ jq nodejs ];
				} ''
					bash ${./tests/pages/run} ${self.packages.${system}.pages}
					node ${./tests/pages/seeded.mjs} ${self.packages.${system}.pages}/README.html
					touch $out
				'';
				test = package system "test";
				# Cross-compile the release build for every supported OS/arch.
				cross = package system "cross";
				build = self.packages.${system}.default;
				# CLI surface suite against a Debug build (banner muted), plus the scoreboard scorer's fixtures.
				cli = nixpkgs.legacyPackages.${system}.runCommand "dna-repeats-cli-tests" {
					nativeBuildInputs = with nixpkgs.legacyPackages.${system}; [ bash jq gnugrep gawk coreutils time luajit ];
				} ''
					MUTE_DEBUG_STATUS=1 bash ${./tests/cli/run} ${package system "debug"}/bin/dna-repeats
					cd ${self} && bash tests/bench/run
					touch $out
				'';
			});
			devShells = forSystems (system: {
				default = nixpkgs.legacyPackages.${system}.mkShell {
					packages = with nixpkgs.legacyPackages.${system}; [ zig hyperfine jq time luajit prodigal hmmer aragorn (import ./nix/infernal.nix { pkgs = nixpkgs.legacyPackages.${system}; }) ];
				};
			});
		};
}
