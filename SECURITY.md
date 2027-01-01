# Security Policy

## Supported versions

| Version | Supported |
|---|---|
| 2.x | ✅ |
| < 2.0 | ❌ |

## Reporting a vulnerability

Please **do not** open a public issue for security vulnerabilities. Instead, use GitHub's private [Security Advisory](https://github.com/mrx7014/TermuxKDE/security/advisories/new) form or contact the maintainer directly.

Include reproduction steps, affected lines, and impact. You will receive an acknowledgement within 7 days when possible.

## Safe usage notes

- This installer runs `pkg upgrade` and installs packages from the official Termux repositories. Review the script before running it:

```bash
curl -fsSL https://raw.githubusercontent.com/mrx7014/TermuxKDE/master/install_termuxkde.sh -o ~/install_termuxkde.sh
less ~/install_termuxkde.sh
bash ~/install_termuxkde.sh
```

- Avoid `curl ... | bash` — it executes unverified code and breaks the confirmation prompt.
- Do not run the installer as `root` (`tsu`); Termux packages must stay owned by the Termux user.
- User-modified configuration files are preserved with `--force-confdef --force-confold`.
