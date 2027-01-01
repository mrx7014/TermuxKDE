# Contributing to TermuxKDE

Thanks for helping improve TermuxKDE!

## Quick checks before opening a PR

```bash
shellcheck install_termuxkde.sh
bash -n install_termuxkde.sh
bash install_termuxkde.sh --help
bash install_termuxkde.sh --version
```

If `shellcheck` is not installed: `pkg install shellcheck` (Termux) or use your distro package manager.

## Guidelines

- Keep the installer POSIX-friendly Bash (`#!/data/data/com.termux/files/usr/bin/bash`), avoid hardcoding `/bin/bash` or `/usr/bin/*` paths.
- Never pipe remote code directly to `bash` in docs; show download → review → run.
- Log all package-manager output to `~/.local/state/termuxkde/install.log`; never hide startup errors in `/dev/null`.
- Add timestamped entries via `log()` for new steps.
- Preserve marker-delimited RC blocks (`# >>> TermuxKDE >>>` / `# <<< TermuxKDE <<<`) so upgrades and uninstalls stay safe.
- Update `CHANGELOG.md` and bump `VERSION` in `install_termuxkde.sh` for user-visible changes.
- Test on a clean Termux install (F-Droid build) with `aarch64` if possible; attach `install.log` and `termux-info` in bug reports.

## Reporting bugs

Open a [bug report](https://github.com/mrx7014/TermuxKDE/issues/new/choose) with:
1. `termux-info` output
2. `~/.local/state/termuxkde/install.log` (or `start.log` for launch issues)
3. Device, Android version, Termux source (F-Droid/GitHub) and Termux:X11 version
4. Exact command you ran and the expected vs actual result

## License

By contributing you agree that your contributions are licensed under the [MIT License](LICENSE).
