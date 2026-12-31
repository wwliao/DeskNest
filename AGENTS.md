# DeskNest development

DeskNest runs offline and displays one pet at a time. Limit changes to this project. Leave the standalone flycatcher and Yaya projects and ChatGPT pets untouched.

Add pets during development using the [bundled pet format](DEVELOPMENT.md#bundled-pets). Ship each pet’s finished PNGs and settings in its own folder. A new pet using existing actions must work without changes to Swift. Keep runtime drawing and motion independent of pet IDs. Never load another pet’s poses, recolor feathers or erase a tail at launch.

Keep file import and asset management out of the user interface.

## Choose a workflow

Read the matching skills before editing. Reproduce reported defects in the exact transition or view that failed. Run commands from the DeskNest root.

- [Motion](.agents/skills/desknest-motion/SKILL.md) for gaze, Follow, Wander, jumps, return routes, tail movement, Relax and sleep timing.
- [Session state](.agents/skills/desknest-session/SKILL.md) for selection, preferences, display changes, visibility, nest movement and return locks or cancellation.
- [Interface](.agents/skills/desknest-ui/SKILL.md) for menus, windows, localization, pointer handling and Launch at Login.
- [Create a pet](.agents/skills/desknest-create-pet/SKILL.md) from a brief or reference image.
- [Import a pet](.agents/skills/desknest-import-pet/SKILL.md) from an existing `spritesheet-extended.png`.
- [Pet artwork](.agents/skills/desknest-pet-art/SKILL.md) for registration, colors, contours, feet, separate tails, size changes, blur and menu portraits.
- [Nest and app icons](.agents/skills/desknest-nest-art/SKILL.md) for perch alignment, nest layers, Finder icons and the GitHub social preview.
- [Verification](.agents/skills/desknest-verify/SKILL.md) for code, artwork, previews, builds and distribution.

## Licensing

Keep code and written documentation under [MIT](LICENSE) and artwork under [CC BY-NC-SA 4.0](LICENSE-ARTWORK.txt). This distinction applies to Swift drawing code and the images it renders. Before adding artwork, check that it can be shared under these terms and retain any required credits.

Keep both licenses in the signed app and both ZIPs. Follow the [distribution checks](.agents/skills/desknest-verify/SKILL.md#distribution) for build or packaging changes.

## Finish the change

Repeat the original steps on the corrected version. Add a regression test for measurable failures. Record visual checks in the relevant skill when automated tests cannot detect the defect.

Keep [README.md](README.md) in English. Update the overview when features, requirements or build steps change. For changes to the images or actions it shows, follow the [README preview workflow](DEVELOPMENT.md#readme-previews).

Update both English and Traditional Chinese in the [installation guide](docs/Installation.txt) when setup or user-visible behavior changes. The Mac ZIP ships this file as `README.txt`. Keep build commands and the project map in [DEVELOPMENT.md](DEVELOPMENT.md). Write developer guidance in English.

For changes confined to developer documentation, skills and their helpers, check links, validate each changed skill's name and description, and run any changed helper on valid and invalid inputs. Skip the app build.

## Git workflow and commit messages

Each commit, push, tag, deployment, GitHub Release, external configuration change or history rewrite requires explicit owner approval. This includes amending and squashing commits. For actions approved together, proceed in order as their checks pass without asking again.

1. Before staging, review the full diff and inspect untracked files. Group related changes into focused, tested commits.
2. Stage only changes for the current commit. Exclude unrelated work, temporary fixtures, confidential data and generated files meant to stay untracked.
3. Before committing, verify that the staged diff contains exactly the intended changes.

Use descriptive project terms in documentation and commit messages. Omit temporary design IDs and internal discussion labels.

Write a one-line English subject in the imperative, such as `Keep pet size consistent across poses`. Aim for fewer than 72 characters. Omit the trailing period and skip Conventional Commits prefixes unless requested. Add a short body only for essential context the subject cannot convey.
