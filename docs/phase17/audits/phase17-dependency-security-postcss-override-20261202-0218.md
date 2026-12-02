# Phase 17 — Dependency security audit: PostCSS transitive override
**Run:** 2 December 2026, 02:18 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`

## Finding

A clean dependency install against the pre-remediation main commit resolved:
- Next.js `15.5.29`.
- PostCSS `8.4.31` nested under Next.js.

`npm audit` reported two vulnerable package entries:
- Next.js: moderate, through its PostCSS dependency.
- PostCSS: high, with multiple advisories affecting versions through `8.5.22`.

The PostCSS advisories include:
- GHSA-qx2v-qp2m-jg93 — CSS stringifier XSS issue.
- GHSA-6g55-p6wh-862q — attacker-controlled source-map path disclosure.
- GHSA-fxqj-rqcc-2cmp — incomplete fix affecting source-map handling.
- GHSA-r28c-9q8g-f849 — source-map path traversal/disclosure.

The installed PostCSS version was `8.4.31`. npm's suggested direct Next.js remediation was Next `16.4.6`, a major-version change. That major upgrade was not applied.

## Remediation

Updated `package.json` with a narrowly scoped npm override:

```json
"overrides": {
  "postcss": "8.5.34"
}
```

The selected version is the registry's current `postcss` version observed during this run and is above the vulnerable advisory ranges. Next.js remains `15.5.29`; no framework major upgrade was made.

Commit: `3abf83b43ba20faa37e98102ee2685bf5626f661`  
Package file blob: `77acaa80803eb2eae1d4b955bd96cb404f5be4cc`

## Verification against the exact committed revision

A Vercel sandbox was reset to exact commit `3abf83b43ba20faa37e98102ee2685bf5626f661`. A temporary lockfile was generated only inside the sandbox for audit verification; no lockfile was added to the repository.

Results:
- `npm install --no-package-lock`: passed; reports zero vulnerabilities.
- `npm audit` against the temporary lockfile: **0 total vulnerabilities** (0 low, 0 moderate, 0 high, 0 critical).
- `npm ls next postcss`: Next `15.5.29` resolves PostCSS `8.5.34` through the override.
- `npm run routes:check`: passed; 73 internal literal links, 28 unique targets, 26 route templates, required header/footer links and category slugs checked.
- `npm run lint`: passed (`tsc --noEmit`).
- `npm run build`: passed; optimized Next.js production build completed and all 79 static pages generated.

## Repository reproducibility note

The repository does not currently contain `package-lock.json`; therefore `npm ci` cannot run against the repository as-is. Vercel's Git build and the verification sandbox used `npm install`. The temporary sandbox lockfile was not committed. A committed lockfile should be considered as a separate reproducibility change after confirming the project's intended package-manager policy.

## Safety boundary

No `npm audit fix --force`, Next.js major upgrade, application credential, database change, billing change, manual deployment, or alias operation was used. The override was tested on the exact committed revision before being recorded here. This dependency audit does not replace a full production penetration test.
