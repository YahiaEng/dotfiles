# Project skill sources

The inventory covers skills read in the available Codex sessions rooted in this checkout, plus the installer used to import them. Only the QA Skills modules used here are included. Each revision below is a Git commit.

| Skill | Upstream | Revision | License |
| --- | --- | --- | --- |
| UI/UX Pro Max | [`.claude/skills/ui-ux-pro-max`](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill/tree/9ea32acb021f2a8cc1389cc941f9219c75d16e8e/.claude/skills/ui-ux-pro-max) | `9ea32acb021f2a8cc1389cc941f9219c75d16e8e` | [MIT](licenses/ui-ux-pro-max.txt) |
| Exploratory, visual, and performance testing | [`skills/`](https://github.com/petrkindlmann/qa-skills/tree/5087a3461d49da76b1e794d9b0bfbd23f38dc75b/skills) | `5087a3461d49da76b1e794d9b0bfbd23f38dc75b` | [MIT](licenses/qa-skills.txt) |
| Playwright | [`.curated/playwright`](https://github.com/openai/skills/tree/49f948faa9258a0c61caceaf225e179651397431/skills/.curated/playwright) | `49f948faa9258a0c61caceaf225e179651397431` | [Apache 2.0](skills/playwright/LICENSE.txt) |
| ImageGen | [`.system/imagegen`](https://github.com/openai/skills/tree/49f948faa9258a0c61caceaf225e179651397431/skills/.system/imagegen) | `49f948faa9258a0c61caceaf225e179651397431` | [Apache 2.0](skills/imagegen/LICENSE.txt) |
| Skill Installer | [`.system/skill-installer`](https://github.com/openai/skills/tree/49f948faa9258a0c61caceaf225e179651397431/skills/.system/skill-installer) | `49f948faa9258a0c61caceaf225e179651397431` | [Apache 2.0](skills/skill-installer/LICENSE.txt) |

For locally executed Playwright commands, use the [repository wrapper](skills/playwright/scripts/playwright_cli.sh). Its upstream examples use the user-level skills path.

The UI/UX Pro Max snapshot includes its runtime resources and standalone tests. Five maintainer tests that require the upstream repository’s generators or fixtures run from that pinned upstream checkout.

ChatGPT Sites (`sites:sites`) and Pages (`pages:write-page`) were also used. Their proprietary plugin packages supply the instructions and connected capabilities through OpenAI. Enable the corresponding plugin for tasks that use that service. The project keeps portable study sources in `docs/`.
