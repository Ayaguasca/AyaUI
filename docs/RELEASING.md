# Releasing a new version

Each version needs the same number in four places: `## Version` in `AyaUI.toc`, `ns.VERSION` in `AyaUI.lua`, a section at the top of `CHANGELOG.md`, and the tag. The release stops if they don't match.

1. Test the change, in the simulator and then in the game.
2. Change the version in `AyaUI.toc` and `AyaUI.lua`.
3. Add a section to the top of `CHANGELOG.md`, like `## 1.2.0 - 2027-01-15`. This text becomes the patch notes. Never remove older sections.
4. If a setting was added or changed, update `README.md` and `docs/curseforge-description.md`.
5. Commit and push. Then tag it with the bare number, without a "v", and push the tag:

   ```
   git tag 1.2.0
   git push origin 1.2.0
   ```

GitHub then builds the zip, makes a GitHub release and uploads it to CurseForge, both with that version's notes. For a test version, tag `1.2.0-beta1`: CurseForge marks it as a beta. The files still say `1.2.0`.

GitHub keeps every release with its zip and notes, and CurseForge lists every file with its own changelog.

## Before the first upload

- **CurseForge project ID:** add the line `## X-Curse-Project-ID: 123456` to `AyaUI.toc`, with the ID from the project page.
- **CurseForge token:** in the GitHub repository, go to Settings > Secrets and variables > Actions and add it as `CF_API_KEY`. It never goes in a file.

Without these two, a tag only makes a GitHub release. After adding them, make a new version to test the upload.

## By hand

- **Screenshots:** put them in `screenshots/<version>/`, so older ones stay, and add new ones to the CurseForge gallery. Use real game screenshots, and check them for names and chat first.
- **The CurseForge page:** the summary, description and logo aren't uploaded by a release. When `docs/curseforge-description.md` changes, paste it into the project page.
