---
description: Review code with fresh eyes — bugs, security, dead code, edge cases
argument-hint: "[file, directory, or 'staged']"
---
Review ${1:-the staged changes (`git diff --cached`)} with "fresh eyes".

Do NOT rush to a verdict. Read all relevant code first, trace through
edge cases, and only then decide. A lazy rubber-stamp review is a
failure — I am asking for a genuinely thorough pass.

Question everything:
- Does each line need to exist? Flag dead code, unused parameters, and
  unnecessary complexity.
- Correctness bugs, logic errors, missed edge cases, forgotten error
  handling, typos.
- Security vulnerabilities (injection, auth bypasses, insecure defaults).
- Performance problems.
- Pre-existing issues you notice along the way — report those too.

This codebase will outlive this session: every shortcut becomes someone
else's burden, and the patterns here will be copied.

Report findings as a concise, prioritized list (critical → minor) with
file paths and line references. For each finding: what's wrong, why it
matters, and the suggested fix. If you find ZERO issues, describe what
you examined and verified — don't just say "looks good".

Do not modify any files — review only.
