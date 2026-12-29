# Changelog

All notable changes to Harmon Dotfiles are documented here.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
Releases are cut manually with `task release:patch|minor|major` (never
automatically on merge).

## [0.21.5](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.21.4...v0.21.5) (2026-12-29)


### Bug Fixes

* sync harmon-devkit skills to v0.88.0 ([1f60fd4](https://github.com/evanharmon1/harmon-dotfiles/commit/1f60fd437541f0d243a62ddb8979fb73df92eee2))

## [0.21.4](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.21.3...v0.21.4) (2026-12-28)


### Bug Fixes

* sync harmon-devkit skills to v0.86.0 ([0490f94](https://github.com/evanharmon1/harmon-dotfiles/commit/0490f94c68977e52d9b598bae5a3e5be9844234a))

## [0.21.3](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.21.2...v0.21.3) (2026-12-20)


### Bug Fixes

* sync harmon-devkit skills to v0.82.1 ([6afb2c8](https://github.com/evanharmon1/harmon-dotfiles/commit/6afb2c82d0b39e8bc5dcd915938b04685b299512))

## [0.21.2](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.21.1...v0.21.2) (2026-12-14)


### Bug Fixes

* sync harmon-devkit skills to v0.80.0 ([cf9ba77](https://github.com/evanharmon1/harmon-dotfiles/commit/cf9ba77ad264c240dd57443fb3de3c421290c411))

## [0.21.1](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.21.0...v0.21.1) (2026-12-06)


### Bug Fixes

* sync harmon-devkit skills to v0.77.0 ([dcea692](https://github.com/evanharmon1/harmon-dotfiles/commit/dcea69295c25534997b5035591cc32ae1a20f670))

## [0.21.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.20.2...v0.21.0) (2026-12-05)


### Features

* **cleanup:** add interactive disk-cleanup level 4 and the Gradle cache ([#183](https://github.com/evanharmon1/harmon-dotfiles/issues/183)) ([89eedd4](https://github.com/evanharmon1/harmon-dotfiles/commit/89eedd4ce229e20e551c1b2d1db839576c2ef72e))
* **cleanup:** tiered Mac disk cleanup script and clean:disk tasks ([#179](https://github.com/evanharmon1/harmon-dotfiles/issues/179)) ([c9e94fb](https://github.com/evanharmon1/harmon-dotfiles/commit/c9e94fbe507bf7c85041673389484620aec62db2))
* **config:** run the local Codex profile at high reasoning effort ([f2e65c4](https://github.com/evanharmon1/harmon-dotfiles/commit/f2e65c457472779650e3c3c5dca9a4c187af74df))
* **config:** use gpt-6.2-sol for the local Codex profile and put cargo on PATH ([b894bb8](https://github.com/evanharmon1/harmon-dotfiles/commit/b894bb860d05f7b5e6912086a320082d1d2b4090))


### Bug Fixes

* **template:** apply harmon-init v5.22.4 ([#185](https://github.com/evanharmon1/harmon-dotfiles/issues/185)) ([08d967c](https://github.com/evanharmon1/harmon-dotfiles/commit/08d967c9cb223f738f591499b48f1cea6695c76e)), closes [#184](https://github.com/evanharmon1/harmon-dotfiles/issues/184)

## [0.20.2](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.20.1...v0.20.2) (2026-11-22)


### Bug Fixes

* **antigravity:** default the Antigravity CLI model to Gemini 4 Neon (Medium) ([#178](https://github.com/evanharmon1/harmon-dotfiles/issues/178)) ([a8c69f6](https://github.com/evanharmon1/harmon-dotfiles/commit/a8c69f6eec6713dc4bfdeab444c26386dc21f56c))
* **claude:** restore the current merge guard ([#176](https://github.com/evanharmon1/harmon-dotfiles/issues/176)) ([e0ab4d4](https://github.com/evanharmon1/harmon-dotfiles/commit/e0ab4d45c2ce6124d654b6663723dede0b8548d0))

## [0.20.1](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.20.0...v0.20.1) (2026-11-15)


### Bug Fixes

* sync harmon-devkit skills to v0.69.0 ([#173](https://github.com/evanharmon1/harmon-dotfiles/issues/173)) ([8804fc3](https://github.com/evanharmon1/harmon-dotfiles/commit/8804fc3b834fb09a9a0e449f55ad6a98cb04bce1))

## [0.20.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.19.4...v0.20.0) (2026-11-04)


### Features

* **claude:** allow the deferred-findings sidecar in protect-files ([#164](https://github.com/evanharmon1/harmon-dotfiles/issues/164)) ([8d90bee](https://github.com/evanharmon1/harmon-dotfiles/commit/8d90beeae8c77f42bb9ee8b3e1f30cb868eae5f7))


### Bug Fixes

* **claude:** narrow the gh allow rule to reviewed dev-loop subcommands ([#165](https://github.com/evanharmon1/harmon-dotfiles/issues/165)) ([e8fb593](https://github.com/evanharmon1/harmon-dotfiles/commit/e8fb593ab2d91af3d201afc7cfffb6e428979d2f))
* **claude:** restore the current merge guard and protect-files hooks ([#169](https://github.com/evanharmon1/harmon-dotfiles/issues/169)) ([d9ce281](https://github.com/evanharmon1/harmon-dotfiles/commit/d9ce281c7d5b648174c59fdd3da0e1eee3762f1e))
* **claude:** run one current merge guard per Bash call and report stale deployed hooks ([#167](https://github.com/evanharmon1/harmon-dotfiles/issues/167)) ([a4be5e6](https://github.com/evanharmon1/harmon-dotfiles/commit/a4be5e6456e35941a9d8db50c5e0716450688574))

## [0.19.4](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.19.3...v0.19.4) (2026-10-27)


### Bug Fixes

* **claude:** normalize ./ and .. aliases before the protect-files gitlink remap ([#162](https://github.com/evanharmon1/harmon-dotfiles/issues/162)) ([0a15a8b](https://github.com/evanharmon1/harmon-dotfiles/commit/0a15a8bbda08257cc601a7046a720424f5e12fd1))
* **claude:** run gh outside the Bash sandbox through excludedCommands ([#159](https://github.com/evanharmon1/harmon-dotfiles/issues/159)) ([9cea6b8](https://github.com/evanharmon1/harmon-dotfiles/commit/9cea6b8ff580caf516dd0fc9ae876fb4f49ec0c1))

## [0.19.3](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.19.2...v0.19.3) (2026-10-25)


### Bug Fixes

* sync harmon-devkit skills to v0.62.1 ([#155](https://github.com/evanharmon1/harmon-dotfiles/issues/155)) ([a583058](https://github.com/evanharmon1/harmon-dotfiles/commit/a583058327c94f8247805d80af62361fc802b0eb))

## [0.19.2](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.19.1...v0.19.2) (2026-10-18)


### Bug Fixes

* sync harmon-devkit skills to v0.58.1 ([#153](https://github.com/evanharmon1/harmon-dotfiles/issues/153)) ([67f9029](https://github.com/evanharmon1/harmon-dotfiles/commit/67f9029f3dcd58777b779fdcd19a8349bc6599a0))

## [0.19.1](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.19.0...v0.19.1) (2026-10-12)


### Bug Fixes

* **claude:** allow dev-flow-v2 records in protect-files and drop its generated-path blocks ([5d69252](https://github.com/evanharmon1/harmon-dotfiles/commit/5d69252e56cbd75f95ed486490cca6dedad610ff))
* **claude:** match .git case-insensitively in protect-files ([2f32868](https://github.com/evanharmon1/harmon-dotfiles/commit/2f328683d01ad18279a888a4b171effe0bf8d381))
* **claude:** relax protect-files to credential-shaped paths, mirroring harmon-init[#1313](https://github.com/evanharmon1/harmon-dotfiles/issues/1313) ([8b1adde](https://github.com/evanharmon1/harmon-dotfiles/commit/8b1addeae81f37559b8554e5975c046d6e780329))
* **claude:** stop claiming a deferred-findings exception in protect-files ([5915f57](https://github.com/evanharmon1/harmon-dotfiles/commit/5915f570dcde0a64b0e9d091949f149fda942f58))
* sync harmon-devkit skills to v0.55.0 ([#147](https://github.com/evanharmon1/harmon-dotfiles/issues/147)) ([37120fa](https://github.com/evanharmon1/harmon-dotfiles/commit/37120fa5e8c3971e56582e5f95ea3930acd3d137))

## [0.19.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.18.1...v0.19.0) (2026-10-11)


### Features

* **claude:** show each subagent's model in the agent panel ([81ce419](https://github.com/evanharmon1/harmon-dotfiles/commit/81ce4197dcebd4edecde9bc915f7314699e327c8))
* **claude:** show each subagent's model in the agent panel ([4e3a404](https://github.com/evanharmon1/harmon-dotfiles/commit/4e3a404da2a092f7346929062cb543b67aa32d62))


### Bug Fixes

* **brew:** install pnpm from Homebrew only ([5873836](https://github.com/evanharmon1/harmon-dotfiles/commit/58738361e6a6e7b6f056c1a9d929219459c056e4))
* **chezmoi:** deploy private_Brewfile to ~/Brewfile again ([a3112a2](https://github.com/evanharmon1/harmon-dotfiles/commit/a3112a298b1324ace06f033e73e9d556d23aa5ee))
* **chezmoi:** deploy private_Brewfile to ~/Brewfile again ([b0c46e9](https://github.com/evanharmon1/harmon-dotfiles/commit/b0c46e95cdd8df47f5f08172b3e61f000dd4a1db))
* **chezmoi:** keep the subdirectory when checking nested run scripts ([ca8352a](https://github.com/evanharmon1/harmon-dotfiles/commit/ca8352aed057bac385c489f9ed1fbe383e5b35a5))
* **chezmoi:** untrack the iCloud Bunch symlink that breaks chezmoi elsewhere ([5e2952d](https://github.com/evanharmon1/harmon-dotfiles/commit/5e2952d9ce8a6cd180e6074f22943a71064d38e6))
* **chezmoi:** validate the whole source state and require .chezmoiignore ([245661f](https://github.com/evanharmon1/harmon-dotfiles/commit/245661fcc5184009febf93ebb5e01bda8d47e448))
* **claude:** honour narrow panels and strip bidi controls in subagent rows ([fcd5244](https://github.com/evanharmon1/harmon-dotfiles/commit/fcd5244b8633177ae1e771365f87603e6a3f15e0))
* **claude:** keep the model ahead of the description in subagent rows ([fff62b8](https://github.com/evanharmon1/harmon-dotfiles/commit/fff62b84d1bd00b2e1202cab515d36ce493b853d))
* **claude:** make the model the first field of each subagent row ([8f7b4d7](https://github.com/evanharmon1/harmon-dotfiles/commit/8f7b4d7ed38230aa8686cc97dafc6fed2e5960b0))
* **claude:** show the task description, not the progress label ([0258a58](https://github.com/evanharmon1/harmon-dotfiles/commit/0258a58d07c35e5576d7a8243e7a0306b3f30570))

## [0.18.1](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.18.0...v0.18.1) (2026-10-09)


### Bug Fixes

* **antigravity:** manage only the owned keys of the CLI settings, default Gemini 3.8 ([42f8dc6](https://github.com/evanharmon1/harmon-dotfiles/commit/42f8dc6a2f6f2a80baa34a47e937db093ca7dbc9))
* **antigravity:** manage only the owned keys of the CLI settings, default Gemini 3.8 ([30794c1](https://github.com/evanharmon1/harmon-dotfiles/commit/30794c1f2e52b609ed9b60e1c08f2d5d7acbb299))
* **claude:** give each Claude Code setting one owner instead of two writers ([0afd2bf](https://github.com/evanharmon1/harmon-dotfiles/commit/0afd2bfd546b56d861c47994ae353412b86c36df))
* **claude:** give each Claude Code setting one owner instead of two writers ([5948434](https://github.com/evanharmon1/harmon-dotfiles/commit/59484347819d6ee5715d3a49e5ebbcb7fd43f0d9)), closes [#48](https://github.com/evanharmon1/harmon-dotfiles/issues/48)
* **claude:** own every Claude control key instead of stripping kill-switches one by one ([d1a7d46](https://github.com/evanharmon1/harmon-dotfiles/commit/d1a7d46fa7206a497bd3446728d8e30140d7662c)), closes [#48](https://github.com/evanharmon1/harmon-dotfiles/issues/48)
* **claude:** pass through only allow-listed Claude settings ([cb568f2](https://github.com/evanharmon1/harmon-dotfiles/commit/cb568f21292ed00d2e61a184ffbc5c908bbc6762)), closes [#48](https://github.com/evanharmon1/harmon-dotfiles/issues/48)
* **claude:** seed Claude settings by key presence, and never pass hook kill-switches ([82a4dae](https://github.com/evanharmon1/harmon-dotfiles/commit/82a4dae3ed468beeb6812f70f03067b572ddea28)), closes [#48](https://github.com/evanharmon1/harmon-dotfiles/issues/48)
* **codex:** manage only the owned keys of the local Codex profile ([a9cc443](https://github.com/evanharmon1/harmon-dotfiles/commit/a9cc4430aaec380068356ae65748a0db4b3d6a5e))
* **codex:** manage only the owned keys of the local Codex profile ([51d0bff](https://github.com/evanharmon1/harmon-dotfiles/commit/51d0bff202fe7107aa6d1961f0eea68b8c08674c)), closes [#71](https://github.com/evanharmon1/harmon-dotfiles/issues/71)

## [0.18.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.17.6...v0.18.0) (2026-10-08)


### Features

* **claude:** default to Opus with per-model effort, Remote Control, and the Bash sandbox ([100ce49](https://github.com/evanharmon1/harmon-dotfiles/commit/100ce49b458dde2faa6b4aae351fe5a3edc4bb95))
* **claude:** default to Opus with per-model effort, Remote Control, and the Bash sandbox ([bfca354](https://github.com/evanharmon1/harmon-dotfiles/commit/bfca354007fca7eef578d8d774388fac980a869d))
* **claude:** replace git merge ask rules with a branch-aware merge guard ([edd64ba](https://github.com/evanharmon1/harmon-dotfiles/commit/edd64ba49e5eb9a8087760227507cdf9eb00a0f4))
* **claude:** replace git merge ask rules with a branch-aware merge guard ([8ae2761](https://github.com/evanharmon1/harmon-dotfiles/commit/8ae276111725dc21383f90efcc4487efe19aa1be))
* **codex:** default the local CLI profile to gpt-6.1-sol ([906aab8](https://github.com/evanharmon1/harmon-dotfiles/commit/906aab8662d7135e746629a6d04a29e308ee4774))
* **codex:** default the local CLI profile to gpt-6.1-sol ([4b2fa7c](https://github.com/evanharmon1/harmon-dotfiles/commit/4b2fa7ccae4a054137832795b04c0e278dc57d68))


### Bug Fixes

* **chezmoi:** ignore harmon-init template assets so they are not deployed to HOME ([32d7d0f](https://github.com/evanharmon1/harmon-dotfiles/commit/32d7d0f42ea15fb8986f95cbf83cc27ac46417bc))
* **chezmoi:** ignore harmon-init template assets so they are not deployed to HOME ([8fd4efa](https://github.com/evanharmon1/harmon-dotfiles/commit/8fd4efa4757f62af971504d0e905fb8dfca26ca7))
* **claude:** ask when a git subcommand is shell-synthesized ([888f3b6](https://github.com/evanharmon1/harmon-dotfiles/commit/888f3b6033ff0a8c216c64a97e66c53507dc5010))
* **claude:** casefold protected branches, allow pull --rebase, name shipped wrappers ([9adb45f](https://github.com/evanharmon1/harmon-dotfiles/commit/9adb45fda40ce23fc065e53c5ff9b12a10371b7b))
* **claude:** catch attached -c alias definitions and drop committed bytecode ([f57a314](https://github.com/evanharmon1/harmon-dotfiles/commit/f57a314ad41060fdf5fb11462d692076d119541f)), closes [#123](https://github.com/evanharmon1/harmon-dotfiles/issues/123)
* **claude:** check only the invoked one-off alias, and run busybox's applet ([e8e36b5](https://github.com/evanharmon1/harmon-dotfiles/commit/e8e36b5b20a768b2f3c5dc9cf0c25e3fdf65f766)), closes [#123](https://github.com/evanharmon1/harmon-dotfiles/issues/123)
* **claude:** close six parser gaps found by challenge round 1 ([468536e](https://github.com/evanharmon1/harmon-dotfiles/commit/468536e56e3fc1655aeaaa6e3d88a8803bb839fb)), closes [#123](https://github.com/evanharmon1/harmon-dotfiles/issues/123)
* **claude:** close the cycle-3 evaluator, alias and help-option gaps ([4d6d736](https://github.com/evanharmon1/harmon-dotfiles/commit/4d6d7368589bcdceb0e1fc1bd33ed2650ee72ae6)), closes [#123](https://github.com/evanharmon1/harmon-dotfiles/issues/123)
* **claude:** close the merge guard's indirection and command-position gaps ([6d6dfcc](https://github.com/evanharmon1/harmon-dotfiles/commit/6d6dfcc35b13cef85f143ef09b772d1ce24a86be))
* **claude:** close the merge guard's indirection and command-position gaps ([32b11cf](https://github.com/evanharmon1/harmon-dotfiles/commit/32b11cf472f90a1f93db28c5b4c8d32d542d3410)), closes [#128](https://github.com/evanharmon1/harmon-dotfiles/issues/128)
* **claude:** close three merge-guard gaps found by review in harmon-infra ([d80b30a](https://github.com/evanharmon1/harmon-dotfiles/commit/d80b30a5940ab3706da479dc40d0be549375586a))
* **claude:** close three merge-guard gaps found by review in harmon-infra ([4e4479c](https://github.com/evanharmon1/harmon-dotfiles/commit/4e4479c2192390561722a0063838440cf4ca84be))
* **claude:** compare full refs in the merge guard; update the constitution backstop note ([3132f1c](https://github.com/evanharmon1/harmon-dotfiles/commit/3132f1c3e319954fc7c8e57128e5507b959dcfc2))
* **claude:** do not end sudo's shell-flag scan at -- ([e058d13](https://github.com/evanharmon1/harmon-dotfiles/commit/e058d135601bb28ab519a3043183fcb187db6eb0)), closes [#128](https://github.com/evanharmon1/harmon-dotfiles/issues/128)
* **claude:** expand the invoked one-off alias the way git does ([7c5727b](https://github.com/evanharmon1/harmon-dotfiles/commit/7c5727b3c4018c719e64c4c95a8cc55e8fff15fe)), closes [#123](https://github.com/evanharmon1/harmon-dotfiles/issues/123)
* **claude:** keep dashed helper names in search patterns silent after a wrapper ([569bec8](https://github.com/evanharmon1/harmon-dotfiles/commit/569bec8ee9c2eb4fe92f6595484c09a5d7699f66)), closes [#131](https://github.com/evanharmon1/harmon-dotfiles/issues/131)
* **claude:** keep git merge --abort behind the approval prompt ([ce40b42](https://github.com/evanharmon1/harmon-dotfiles/commit/ce40b42f88c2ae833698a0b295f7651cbdb4081d))
* **claude:** keep merge plumbing and dashed git-merge as mentions in the guard ([ef198dc](https://github.com/evanharmon1/harmon-dotfiles/commit/ef198dca4b0871ff4f50ab7488ee40ca4d0a5845))
* **claude:** make the merge guard fail closed on unparsed forms and unknown defaults ([c247f84](https://github.com/evanharmon1/harmon-dotfiles/commit/c247f8456500dc239b40b125bed38e0d9d603423))
* **claude:** match only real git merge/pull invocations, and only in the dev profile ([fe641eb](https://github.com/evanharmon1/harmon-dotfiles/commit/fe641ebaebdbe6f3f2c95403ff33af12e71092ca))
* **claude:** match only real git merge/pull invocations, and only in the dev profile ([ef3da75](https://github.com/evanharmon1/harmon-dotfiles/commit/ef3da75b3f5188698bf7784d9d8dac64ea906b43)), closes [#123](https://github.com/evanharmon1/harmon-dotfiles/issues/123)
* **claude:** put evaluator command lines under the merge/pull word test ([afba478](https://github.com/evanharmon1/harmon-dotfiles/commit/afba478da80ff85e59d97b0bda7cc42d1af25d73)), closes [#123](https://github.com/evanharmon1/harmon-dotfiles/issues/123)
* **claude:** re-sync the global git-merge-guard with the harmon-init reference ([9e28c46](https://github.com/evanharmon1/harmon-dotfiles/commit/9e28c469eee7f2b462b9d4806f613825b4fb2131))
* **claude:** re-sync the global git-merge-guard with the harmon-init reference ([2a4cf1c](https://github.com/evanharmon1/harmon-dotfiles/commit/2a4cf1c9e370cc5787cfabdf6ab0e3c3bd4ba88d)), closes [#118](https://github.com/evanharmon1/harmon-dotfiles/issues/118)
* **claude:** read cmd lines by invariant, not by switch spelling ([634f5be](https://github.com/evanharmon1/harmon-dotfiles/commit/634f5be4a20447e64921189dbcdce101b3114418)), closes [#128](https://github.com/evanharmon1/harmon-dotfiles/issues/128)
* **claude:** read each command with and without comments before deciding ([63e13ab](https://github.com/evanharmon1/harmon-dotfiles/commit/63e13abf92aaebfd8e74d8a467e0b255deda5242))
* **claude:** read every -c payload as a script, whatever program takes it ([c79cee4](https://github.com/evanharmon1/harmon-dotfiles/commit/c79cee487f9afb78bbbf2a728a2f1f66b3d2268f)), closes [#123](https://github.com/evanharmon1/harmon-dotfiles/issues/123)
* **claude:** read herdr dispatch words from expansions, and sudo option prefixes ([64b05e8](https://github.com/evanharmon1/harmon-dotfiles/commit/64b05e8e9631cd7b4797530afb638b7ede83ffa9)), closes [#128](https://github.com/evanharmon1/harmon-dotfiles/issues/128)
* **claude:** read herdr runs, cmd's attached payload, and sudo clusters robustly ([d0d8bc6](https://github.com/evanharmon1/harmon-dotfiles/commit/d0d8bc6aee92dac6f43b881db9b1b9beeb97e158)), closes [#128](https://github.com/evanharmon1/harmon-dotfiles/issues/128)
* **claude:** read sudo's shell mode anywhere before --, not by option grammar ([c9823ca](https://github.com/evanharmon1/harmon-dotfiles/commit/c9823ca63cc0295a07bab2abb1ef67093290fa7c)), closes [#128](https://github.com/evanharmon1/harmon-dotfiles/issues/128)
* **claude:** read trap actions as scripts, and treat git grep -c as a count ([78cfd88](https://github.com/evanharmon1/harmon-dotfiles/commit/78cfd8887fbf3a3eb0a941a42591f2e352b27947)), closes [#123](https://github.com/evanharmon1/harmon-dotfiles/issues/123)
* **claude:** read wrapper and env long-option abbreviations ([2d63ae2](https://github.com/evanharmon1/harmon-dotfiles/commit/2d63ae2df6420ea28686c00e09284abb57cb375e)), closes [#128](https://github.com/evanharmon1/harmon-dotfiles/issues/128)
* **claude:** run the evaluator word test over decoded words too ([9e8b1f9](https://github.com/evanharmon1/harmon-dotfiles/commit/9e8b1f93cf3f2642857c4443e5bac1923549c6e9)), closes [#123](https://github.com/evanharmon1/harmon-dotfiles/issues/123)
* **claude:** scope /c to cmd and require herdr's pane run pair ([e382c50](https://github.com/evanharmon1/harmon-dotfiles/commit/e382c50e91b26d21a2c7b0b1eaa81eedc6ce5b44)), closes [#128](https://github.com/evanharmon1/harmon-dotfiles/issues/128)
* **claude:** stop a mid-word # from hiding a merge; catch expanded subcommands ([4f626f1](https://github.com/evanharmon1/harmon-dotfiles/commit/4f626f192e63564fd4c65a320ef4a51a12bacca5))
* **claude:** strip exact remote names and reject CDPATH-dependent cd targets ([92676d6](https://github.com/evanharmon1/harmon-dotfiles/commit/92676d6029ea285b0dc1ab43a5c3c5d9aff53a64))
* **claude:** take git pull --rebase off the merge guard's silent path ([258f794](https://github.com/evanharmon1/harmon-dotfiles/commit/258f794627bd246a7aad4fbd518853ee39ef209c))
* **claude:** treat a search tool's -c as a count, and read time/caffeinate options ([494ab08](https://github.com/evanharmon1/harmon-dotfiles/commit/494ab0830ef65393ad896e2c78a021c39b414ff8)), closes [#123](https://github.com/evanharmon1/harmon-dotfiles/issues/123)
* **claude:** treat coproc as an evaluator and cmd's own expansions as unknown ([bf56ef8](https://github.com/evanharmon1/harmon-dotfiles/commit/bf56ef81cbce8764ff572a65aa2b66f84f474186)), closes [#128](https://github.com/evanharmon1/harmon-dotfiles/issues/128)
* **claude:** treat every word after a wrapper as a possible command ([bca90ca](https://github.com/evanharmon1/harmon-dotfiles/commit/bca90ca11f2cff5c29dc0a117c0a0222134496c9))
* **claude:** treat every word after a wrapper as a possible command ([0b4cd75](https://github.com/evanharmon1/harmon-dotfiles/commit/0b4cd75f951d9ceb45b66d1bd030b7aa95f538f7)), closes [#131](https://github.com/evanharmon1/harmon-dotfiles/issues/131)
* **claude:** treat xargs replacement tokens as dynamic, and scope sudo and herdr ([43e686f](https://github.com/evanharmon1/harmon-dotfiles/commit/43e686f40cbe003683fcf7e136f289ff21dc7402)), closes [#128](https://github.com/evanharmon1/harmon-dotfiles/issues/128)
* sync harmon-devkit skills to v0.50.0 ([5fa01ec](https://github.com/evanharmon1/harmon-dotfiles/commit/5fa01ec6a2e14bc321f1c48c8bbf67f16492de74))
* sync harmon-devkit skills to v0.50.0 ([3af8c18](https://github.com/evanharmon1/harmon-dotfiles/commit/3af8c18a3afec1842b45a325a32ef758ae36816e))


### Reverts

* keep every word after a wrapper a possible command, and {} dynamic ([fa71c4d](https://github.com/evanharmon1/harmon-dotfiles/commit/fa71c4d668c39f030a25ab6696969f5a235d8a2b)), closes [#131](https://github.com/evanharmon1/harmon-dotfiles/issues/131)

## [0.17.6](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.17.5...v0.17.6) (2026-09-24)


### Bug Fixes

* **lint:** format test script heredocs for shfmt 3.14 ([29fe7a4](https://github.com/evanharmon1/harmon-dotfiles/commit/29fe7a44b506337c7fb620cc9c6f6ed5d1d7f010))
* sync harmon-devkit skills to v0.46.0 ([879d911](https://github.com/evanharmon1/harmon-dotfiles/commit/879d91187591e7c4859f45e3b183147923e87726))
* sync harmon-devkit skills to v0.46.0 ([3aab2d7](https://github.com/evanharmon1/harmon-dotfiles/commit/3aab2d7af1dbee881c95add812e016d794cdcb54))

## [0.17.5](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.17.4...v0.17.5) (2026-09-13)


### Bug Fixes

* sync harmon-devkit skills to v0.44.0 ([fa84035](https://github.com/evanharmon1/harmon-dotfiles/commit/fa84035f66195748237cab90552c647c223051aa))
* sync harmon-devkit skills to v0.44.0 ([f7e47b0](https://github.com/evanharmon1/harmon-dotfiles/commit/f7e47b0fab868508d47a5360e02cb86c19eaefe7))

## [0.17.4](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.17.3...v0.17.4) (2026-09-08)


### Bug Fixes

* **ci:** deduplicate test:hooks and add missing offline tests to build workflow ([8f677d6](https://github.com/evanharmon1/harmon-dotfiles/commit/8f677d67ebafdc7c4a6401946183486bb4e0d67c))
* sync harmon-devkit skills to v0.39.0 ([30c79ee](https://github.com/evanharmon1/harmon-dotfiles/commit/30c79eea8f21031a20b857f958c5ec94c1adf5f2))
* sync harmon-devkit skills to v0.39.0 ([ac52d62](https://github.com/evanharmon1/harmon-dotfiles/commit/ac52d626d63dd57c071e67335b0d84c65fabc2fd))

## [0.17.3](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.17.2...v0.17.3) (2026-08-31)


### Bug Fixes

* sync harmon-devkit skills to v0.37.0 ([17fa73f](https://github.com/evanharmon1/harmon-dotfiles/commit/17fa73f5ea87a227c77fbb2f393315e2dcaf092e))
* sync harmon-devkit skills to v0.37.0 ([299fff6](https://github.com/evanharmon1/harmon-dotfiles/commit/299fff68730133cb75eab0f6350ddc5038b6c33b))

## [0.17.2](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.17.1...v0.17.2) (2026-08-28)


### Bug Fixes

* **agents:** anchor agy-adapter to worktree root and fail open on missing hooks ([0e73ec8](https://github.com/evanharmon1/harmon-dotfiles/commit/0e73ec8cb47dbdb990e0e9a30bc49264dc2c7f12))
* **agents:** anchor agy-adapter to worktree root and fail open on missing hooks ([8a0bcca](https://github.com/evanharmon1/harmon-dotfiles/commit/8a0bccaa7c7ab63b7da2bd45115bc364b4b66267))
* **agents:** preserve non-git working directories ([6c32f73](https://github.com/evanharmon1/harmon-dotfiles/commit/6c32f734a91d1e4c495829307b826c1461a63185))

## [0.17.1](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.17.0...v0.17.1) (2026-08-24)


### Bug Fixes

* sync harmon-devkit skills to v0.35.0 ([e628dea](https://github.com/evanharmon1/harmon-dotfiles/commit/e628deafdd72e16bf9774bfa1ef77d6c2cc3f916))
* sync harmon-devkit skills to v0.35.0 ([eb544da](https://github.com/evanharmon1/harmon-dotfiles/commit/eb544da98e2a57898c872c37baa1bfbd9004c0fd))

## [0.17.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.16.0...v0.17.0) (2026-08-22)


### Features

* **claude:** enable Remote Control at startup via chezmoi run script ([cf15899](https://github.com/evanharmon1/harmon-dotfiles/commit/cf15899a2c635163a293394a139a276cc13d9749))
* **claude:** enable Remote Control at startup via chezmoi run script ([850ee68](https://github.com/evanharmon1/harmon-dotfiles/commit/850ee68f8294cf79d6dda11c8fefbc8e25df7344)), closes [#67](https://github.com/evanharmon1/harmon-dotfiles/issues/67)
* **pm:** fit label registry to this repo — dotfiles domains and subsystem areas ([fd0b861](https://github.com/evanharmon1/harmon-dotfiles/commit/fd0b861f574e50043eb8820c21c776217182e5e4))
* **pm:** fit label registry to this repo — dotfiles domains and subsystem areas ([c58c2c2](https://github.com/evanharmon1/harmon-dotfiles/commit/c58c2c2c920e8c0a424f5ac57f5beef0d9c4df9c))


### Bug Fixes

* **claude:** follow symlinked ~/.claude.json; require boolean true; refuse dirs ([63437e3](https://github.com/evanharmon1/harmon-dotfiles/commit/63437e366c3cfb42bb2e9864952e56fc6cbfc100)), closes [#67](https://github.com/evanharmon1/harmon-dotfiles/issues/67)
* **claude:** never fail apply on filesystem errors; atomic first write ([5b38d34](https://github.com/evanharmon1/harmon-dotfiles/commit/5b38d34370359c077ab28425bca5cad6baaa771f)), closes [#67](https://github.com/evanharmon1/harmon-dotfiles/issues/67)
* **claude:** probe GNU stat before BSD stat; run the config test in CI ([51a1e63](https://github.com/evanharmon1/harmon-dotfiles/commit/51a1e63dc0933645084bb41148979202be34f83f)), closes [#67](https://github.com/evanharmon1/harmon-dotfiles/issues/67)
* **claude:** require a single top-level JSON object before rewriting ([1f3d7a3](https://github.com/evanharmon1/harmon-dotfiles/commit/1f3d7a3ec1e0591a331636156dc3c679d6d29544)), closes [#67](https://github.com/evanharmon1/harmon-dotfiles/issues/67)
* **claude:** skip the rewrite when ~/.claude.json changes underneath ([7e8158b](https://github.com/evanharmon1/harmon-dotfiles/commit/7e8158b6f0439e986bf90efa75bd9fde7183c371)), closes [#67](https://github.com/evanharmon1/harmon-dotfiles/issues/67)

## [0.16.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.15.0...v0.16.0) (2026-08-21)


### Features

* **antigravity:** set Gemini 3.7 Flash (High) as default model ([feb322a](https://github.com/evanharmon1/harmon-dotfiles/commit/feb322a5679c3ac69f2d477ec3f40b17e7c16f95))
* **antigravity:** set Gemini 3.7 Flash (High) as default model ([592db3e](https://github.com/evanharmon1/harmon-dotfiles/commit/592db3e3b722cbf7369ff828ec40491228e991fc))

## [0.15.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.14.0...v0.15.0) (2026-08-21)


### Features

* add agy settings to disable feedback survey ([dfc747c](https://github.com/evanharmon1/harmon-dotfiles/commit/dfc747cd5d6fa2c37d5b72d8aa37a860065287de))
* add agy settings to disable feedback survey ([ac36d44](https://github.com/evanharmon1/harmon-dotfiles/commit/ac36d44295289d20ba24c78f6884531fb4c80c75))
* add pnpm global install setup ([cbf8fb7](https://github.com/evanharmon1/harmon-dotfiles/commit/cbf8fb7df8769a7041fda91c9950bf9fec5f7586))
* add pnpm global install setup ([3fbce9a](https://github.com/evanharmon1/harmon-dotfiles/commit/3fbce9a17fe8b8ff0657ce79506e553ba6526507))

## [0.14.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.13.0...v0.14.0) (2026-08-21)


### Features

* **antigravity:** enable stack_with_default for gemini CLI settings ([c240f96](https://github.com/evanharmon1/harmon-dotfiles/commit/c240f96bfd7421a4ab26f8a8000b143c5f25faef))
* **antigravity:** enable stack_with_default for gemini CLI settings ([9550830](https://github.com/evanharmon1/harmon-dotfiles/commit/9550830fc5800361498f8711d33103253716489c))

## [0.13.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.12.0...v0.13.0) (2026-08-21)


### Features

* **antigravity:** add statusline renderer and settings ([98d1dca](https://github.com/evanharmon1/harmon-dotfiles/commit/98d1dcadb1832f68950cfd73dd2e07c912142c45))
* **antigravity:** add statusline renderer and settings ([baf5679](https://github.com/evanharmon1/harmon-dotfiles/commit/baf56793dec49b1b041fdf7bb96a0562227f5322))
* **antigravity:** switch agy CLI to always-proceed with a deny block ([20a4683](https://github.com/evanharmon1/harmon-dotfiles/commit/20a46836b39e7c835444d91d3a16289565d52d9d))
* **antigravity:** switch agy CLI to always-proceed with a deny block ([374f08c](https://github.com/evanharmon1/harmon-dotfiles/commit/374f08c1f786a959cb71649d70db8a330ec23465))

## [0.12.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.11.1...v0.12.0) (2026-08-19)


### Features

* **claude:** archive session transcripts on SessionEnd ([eefdb2c](https://github.com/evanharmon1/harmon-dotfiles/commit/eefdb2cbd6d39d795ed325905c195de49f132c24))
* **claude:** archive session transcripts on SessionEnd ([798daa3](https://github.com/evanharmon1/harmon-dotfiles/commit/798daa343cbd59aca871fc60f300710a6a2fbc33))
* **opencode:** add personal baseline config ([6201768](https://github.com/evanharmon1/harmon-dotfiles/commit/620176841e60dc0ac6f35b5aa57fdf5270f162df))
* **opencode:** add personal baseline config ([91188fb](https://github.com/evanharmon1/harmon-dotfiles/commit/91188fb719cc6554a88deba8917f6ae51a9517a7))

## [0.11.1](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.11.0...v0.11.1) (2026-08-10)


### Bug Fixes

* update claude settings for auto mode and unpin effort ([cb7895b](https://github.com/evanharmon1/harmon-dotfiles/commit/cb7895b1ce102c4237a5851a1e5b31a4447f195d))
* update claude settings for auto mode and unpin effort ([b671530](https://github.com/evanharmon1/harmon-dotfiles/commit/b671530a639d0dc08bf990beb6328fe5ce00729a))

## [0.11.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.10.0...v0.11.0) (2026-08-09)


### Features

* pair local Claude and Codex CLI configuration ([446abc3](https://github.com/evanharmon1/harmon-dotfiles/commit/446abc395c206d6b6d600f39f275381165e69ffd))
* pair local Claude and Codex CLI configuration ([40276d9](https://github.com/evanharmon1/harmon-dotfiles/commit/40276d9c64bb03ecb97131355548e517c50d65c6))


### Bug Fixes

* close attached Git option bypass ([6157a56](https://github.com/evanharmon1/harmon-dotfiles/commit/6157a56a623151bdf9be1a220451133abda11f6b))
* close Codex dispatch bypasses ([5efcb64](https://github.com/evanharmon1/harmon-dotfiles/commit/5efcb6428277743b6791611753281bfd3e44d7ae))
* close Codex policy edge cases ([2b22d4e](https://github.com/evanharmon1/harmon-dotfiles/commit/2b22d4ef110b0d910dc0c1d4c13cbd52b682b669))
* consume variadic Codex images ([2da593d](https://github.com/evanharmon1/harmon-dotfiles/commit/2da593d0267c6a46483b23e90a2b3674e39ddecb))
* cover Codex wrapper runtime cases ([8c823ba](https://github.com/evanharmon1/harmon-dotfiles/commit/8c823bab2625b0d0944bb245d9dff9c5bc0a8b8f))
* harden Codex config safeguards ([cdca0bf](https://github.com/evanharmon1/harmon-dotfiles/commit/cdca0bfddb0e031917fc4072c23286575b7449f2))
* normalize protected Codex config paths ([72704bf](https://github.com/evanharmon1/harmon-dotfiles/commit/72704bf58a27c7fff7e85fc7e5f8cb462719de73))
* normalize protected system paths ([6450be3](https://github.com/evanharmon1/harmon-dotfiles/commit/6450be37296ec8621439ca9701526246c1c31ff9))
* preserve attached Codex image values ([591d09d](https://github.com/evanharmon1/harmon-dotfiles/commit/591d09d845a3b8573e830c06b77c8a664c79714b))
* preserve Codex administrative commands ([da239e7](https://github.com/evanharmon1/harmon-dotfiles/commit/da239e7408b9487e0b33be250fc0c9e997ffd482))
* preserve explicit Codex profiles ([81bc21e](https://github.com/evanharmon1/harmon-dotfiles/commit/81bc21ef50804acc25e9e12979b61c26dd60c5f8))
* scope Codex config protection to user settings ([e96f045](https://github.com/evanharmon1/harmon-dotfiles/commit/e96f045060bed34cd18ad34512a29dd2409b0b2d))
* validate TOML portably in CI ([55caaff](https://github.com/evanharmon1/harmon-dotfiles/commit/55caaff1ecd8445283a109b152830380ea9e708b))

## [0.10.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.9.0...v0.10.0) (2026-08-09)


### Features

* **antigravity:** enable sandboxed autonomous mode ([9877e7b](https://github.com/evanharmon1/harmon-dotfiles/commit/9877e7b0aad0ed9ff68b6f530e1733461a7ef769))
* **antigravity:** enable sandboxed autonomous mode ([b8ddac4](https://github.com/evanharmon1/harmon-dotfiles/commit/b8ddac4d6e9eaa24381b5f3e14a55a0ed412b733))

## [0.9.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.8.1...v0.9.0) (2026-08-08)


### Features

* add additional repos to agy trustedWorkspaces ([5e83aff](https://github.com/evanharmon1/harmon-dotfiles/commit/5e83aff3ad0bd5fdcb4328e11a79b331a3772e31))
* add comprehensive list of safe read-only commands to agy allowlist ([103b228](https://github.com/evanharmon1/harmon-dotfiles/commit/103b228958d4a4148ac76cdf8edb13fdda92dfdc))
* add ls and git status to allowed commands in agy ([5ec2de0](https://github.com/evanharmon1/harmon-dotfiles/commit/5ec2de03041890a70a81e59b1a23a45142e93f3d))
* add platform repos to agy trustedWorkspaces ([1c5604c](https://github.com/evanharmon1/harmon-dotfiles/commit/1c5604c9aa6dbec5cffad894ba6400a726faa8a4))
* **agents:** add wildcards to safe command allowlist for agy ([f5e0811](https://github.com/evanharmon1/harmon-dotfiles/commit/f5e08119fd1c1324d61ca13a9df25632ea1bf3c8))
* **claude:** default to opus-4-8, add Herdr session hook, lower effort to medium ([612a6d8](https://github.com/evanharmon1/harmon-dotfiles/commit/612a6d8e591eca26665f9365f4e31c84349571c7))
* port agy hooks and setup adapter ([9d9c73c](https://github.com/evanharmon1/harmon-dotfiles/commit/9d9c73c740d3d19e65e722d0826a23b394d67586))
* port agy hooks and setup adapter ([a603d1c](https://github.com/evanharmon1/harmon-dotfiles/commit/a603d1c30764b9bb02d2d7fc2f9611e43dc3d5b1))


### Bug Fixes

* address codex P2s for hook resilience ([6c4f794](https://github.com/evanharmon1/harmon-dotfiles/commit/6c4f794c9cfde7c6dbbe1cbe858ba25d0bf52389))
* address codex P2s in session-start-context ([4ee0922](https://github.com/evanharmon1/harmon-dotfiles/commit/4ee09224b06b6c42dec6540314cdb3be85f37da1))
* **hooks:** address codex review findings on arg parsing ([538b9ed](https://github.com/evanharmon1/harmon-dotfiles/commit/538b9ed8663ee3d656e8d6111a1fd8f06ce0a2c1))
* **hooks:** address edge cases around remote owners and pathspecs ([f44ed07](https://github.com/evanharmon1/harmon-dotfiles/commit/f44ed07375e958921edc77f174d2728d83f21888))
* **hooks:** address edge cases around short option parsing and templating ([2f598fd](https://github.com/evanharmon1/harmon-dotfiles/commit/2f598fdbfaf69ae76fd5ec6a60521394da3b06a4))
* **hooks:** address further codex review findings on hook robustness ([133628f](https://github.com/evanharmon1/harmon-dotfiles/commit/133628f6b91a74f9184a1545195960a54642e0f4))
* **hooks:** address further codex review findings on isolated stderr and .git matching ([1afef7c](https://github.com/evanharmon1/harmon-dotfiles/commit/1afef7cb74fbd1e57e60d7ad0eec4164472a95fa))
* **hooks:** address further edge cases from codex review ([e24aaaa](https://github.com/evanharmon1/harmon-dotfiles/commit/e24aaaa7974c7c8bcfb44cc927998d9a9eb715ca))
* **hooks:** address further edge cases from codex review ([db4be8d](https://github.com/evanharmon1/harmon-dotfiles/commit/db4be8d83cfba837a4d4e7d94f3ff40b3a7c6586))
* **hooks:** escape jinja delimiters in bash sed command ([8651c45](https://github.com/evanharmon1/harmon-dotfiles/commit/8651c45f825b49efd8d93241a4063c10e5be0978))
* **hooks:** fail open on missing commit-msg task and increase timeout ([f3a294f](https://github.com/evanharmon1/harmon-dotfiles/commit/f3a294f985b2415e4c711e46ecefe26d152dce56))
* **hooks:** join repeated message arguments with actual newlines ([9dc66d9](https://github.com/evanharmon1/harmon-dotfiles/commit/9dc66d9ad2fa52430a300607cccd33a25ff77ac0))
* **hooks:** match parsed remote owner exactly ([598d31c](https://github.com/evanharmon1/harmon-dotfiles/commit/598d31cf0c9904fadea3239146de0630e23502e4))
* **hooks:** support gtimeout and improve block-no-verify parsing ([8e8b27d](https://github.com/evanharmon1/harmon-dotfiles/commit/8e8b27d883867918acb1bf02b0f84dd33d58afcd))
* map file_path for adapter hooks ([0a6af9d](https://github.com/evanharmon1/harmon-dotfiles/commit/0a6af9d29ed0b7ac5bb14f3b1d331a1988d9c3c7))
* resolve lint errors in hooks ([8e143ec](https://github.com/evanharmon1/harmon-dotfiles/commit/8e143ecf0f22cb6234b7ac0a33688c22b087eccf))

## [0.8.1](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.8.0...v0.8.1) (2026-08-03)


### Bug Fixes

* move ADR 0002 git transport config to the host XDG layer ([fefaefe](https://github.com/evanharmon1/harmon-dotfiles/commit/fefaefe8957d9bdae4a0064f24b12d44643ba90f))
* move ADR 0002 git transport config to the host XDG layer ([d182816](https://github.com/evanharmon1/harmon-dotfiles/commit/d182816413790f000999ce6631a7d2c8aa3b4777)), closes [#42](https://github.com/evanharmon1/harmon-dotfiles/issues/42)

## [0.8.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.7.0...v0.8.0) (2026-08-01)


### Features

* authenticate GitHub git operations via gh credential helper ([9b354fd](https://github.com/evanharmon1/harmon-dotfiles/commit/9b354fd80cb9b9a4c112241bed13fa153025d57f))
* authenticate GitHub git operations via gh credential helper ([625d67d](https://github.com/evanharmon1/harmon-dotfiles/commit/625d67db5096262b872032bb25693cc04e1e9d5d))


### Bug Fixes

* place github.com credential block before includeIf sections ([d2b5c13](https://github.com/evanharmon1/harmon-dotfiles/commit/d2b5c13647fb2cd4c66c2060f3726663279b40dc))
* render the github.com block only when gh is authenticated ([999b27f](https://github.com/evanharmon1/harmon-dotfiles/commit/999b27f30dcad27e74ad636a44d15e8579775d4e))
* rewrite gist and port-443 SSH endpoints to HTTPS too ([bfde849](https://github.com/evanharmon1/harmon-dotfiles/commit/bfde84988f677e49d835451078e66a569b0a74ba))
* scope the apply-time auth check to github.com ([8a1ab4c](https://github.com/evanharmon1/harmon-dotfiles/commit/8a1ab4c251a5b5eba9a22813488ee58dbf30e3c6))
* update constitution rule 1 stop condition to require shepherding ([6f6972d](https://github.com/evanharmon1/harmon-dotfiles/commit/6f6972d762422fcbeef1c9bcdd4a46f7e0a9a0ee))
* update constitution rule 1 stop condition to require shepherding ([310a32d](https://github.com/evanharmon1/harmon-dotfiles/commit/310a32dbe691bfe2040e0b1208ff129e0443b6ba)), closes [#26](https://github.com/evanharmon1/harmon-dotfiles/issues/26)

## [0.7.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.6.0...v0.7.0) (2026-07-30)


### Features

* add Claude GLM launcher ([244f75b](https://github.com/evanharmon1/harmon-dotfiles/commit/244f75b3997139643ab896ccc88e2c40223345a2))
* add Claude GLM launcher ([cc954eb](https://github.com/evanharmon1/harmon-dotfiles/commit/cc954eba8f4c4cc2fc4f66b97540b42450b07f46))

## [0.6.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.5.0...v0.6.0) (2026-07-30)


### Features

* **shell:** add Claude provider wrappers ([5235e12](https://github.com/evanharmon1/harmon-dotfiles/commit/5235e12685d0d5d730c2756780931d57a8e1c86c))
* **shell:** add Claude provider wrappers ([079f195](https://github.com/evanharmon1/harmon-dotfiles/commit/079f1951210afe9ca0c6330260debcb583113c66))
* **shell:** load Claude keys with 1Password ([503c66f](https://github.com/evanharmon1/harmon-dotfiles/commit/503c66f8782870bdc0deb7b385ab52a1caf39164))


### Bug Fixes

* **shell:** preserve TTY for Claude wrappers ([dcfda80](https://github.com/evanharmon1/harmon-dotfiles/commit/dcfda80c29dfe5015b0fda0881fe08c940f95eac))
* **shell:** preserve TTY for Claude wrappers ([51e6af0](https://github.com/evanharmon1/harmon-dotfiles/commit/51e6af051606bb4de18f2ccf8cc8e0443416f996))
* **shell:** silence unavailable connector warning ([e1de5cf](https://github.com/evanharmon1/harmon-dotfiles/commit/e1de5cf68766976e91ec52007eb28fd50d948643))
* **shell:** silence unavailable connector warning ([4fdfa20](https://github.com/evanharmon1/harmon-dotfiles/commit/4fdfa200bd53e41ed5219bf19d26f56318d444d1))

## [0.5.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.4.0...v0.5.0) (2026-07-29)


### Features

* **agent-deck:** manage config with chezmoi ([d5d4f9e](https://github.com/evanharmon1/harmon-dotfiles/commit/d5d4f9ebc1476aaa8b51e05fb2971f8bf3f020da))
* **agent-deck:** manage config with chezmoi ([94ef7a4](https://github.com/evanharmon1/harmon-dotfiles/commit/94ef7a44ed17e25e0d0d323c434cc12ca9021cb2))

## [0.4.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.3.0...v0.4.0) (2026-07-05)


### Features

* **claude:** constitution rule 7 — password managers are read-only ([cda6648](https://github.com/evanharmon1/harmon-dotfiles/commit/cda664894e1c79ba30f8a878abf7ff31a411adf7))
* **claude:** constitution rule 7 — password managers are read-only ([0352d6b](https://github.com/evanharmon1/harmon-dotfiles/commit/0352d6bfa0141296f879f0bc9c36b82b38ffc6d5))

## [0.3.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.2.0...v0.3.0) (2026-07-04)


### Features

* declare chezmoi management with a header in every managed file ([880143b](https://github.com/evanharmon1/harmon-dotfiles/commit/880143bc6ff1c2a62e489ff637e052c31e07ad09))
* declare chezmoi management with a header in every managed file ([a5fcf10](https://github.com/evanharmon1/harmon-dotfiles/commit/a5fcf105f3ca4e8dca119248b8e3a59da4aec513))


### Bug Fixes

* header the Linux-variant ghostty/aichat sources too (deploy on non-macOS) ([d005559](https://github.com/evanharmon1/harmon-dotfiles/commit/d0055592ab9e0c8bc8adce55925fbf13164fa86a))

## [0.2.0](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.1.1...v0.2.0) (2026-07-04)


### Features

* **claude:** add global constitution (~/.claude/CLAUDE.md) + merge-guard ask rules ([85117ee](https://github.com/evanharmon1/harmon-dotfiles/commit/85117ee59097e36867bcba6a9614ddc2c7e40ebb))
* **claude:** global constitution file + merge-guard ask rules ([30e4f5f](https://github.com/evanharmon1/harmon-dotfiles/commit/30e4f5f92fe476014371eca2dbc8decbaefc3baa))


### Bug Fixes

* stop globally ignoring *.zip ([2a38a61](https://github.com/evanharmon1/harmon-dotfiles/commit/2a38a61ee72b2cfd917333ca65168fe363d4981a))
* stop globally ignoring *.zip ([8ee3bdf](https://github.com/evanharmon1/harmon-dotfiles/commit/8ee3bdfb09f3cecca5fcfa740336a3a4ec7d2004))

## [0.1.1](https://github.com/evanharmon1/harmon-dotfiles/compare/v0.1.0...v0.1.1) (2026-07-03)


### Bug Fixes

* add root Brewfile for repo tooling; stop chezmoi deploying repo files ([fa83407](https://github.com/evanharmon1/harmon-dotfiles/commit/fa83407d4e44fde7497d0fdb162b10c16f6bd484))

## [Unreleased]

### Added

- Initial repository scaffolding generated from [harmon-init](https://github.com/evanharmon1/harmon-init) on 2026-06-27.
