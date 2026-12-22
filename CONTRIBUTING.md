# Contributing to Tare

Thanks for helping make Tare safer and smarter!

## Principles

1. **Zero external dependencies.** Everything in `TareCore`, `TareApp`, and `TareCLI` must build with Apple system frameworks only.
2. **Safety before aggressiveness.** Any new scanner rule must justify its `RiskTier` (`safe` vs `review` vs `protected`) and avoid deleting user-authored data.
3. **Verify before deleting.** Prefer marker files (`Cargo.toml`, `pyvenv.cfg`, `package.json`) and reference-graph checks (like `OllamaAuditor`) over naive name matching.
4. **Test every rule.** Add unit tests under `Tests/TareCoreTests/` using isolated temporary directories — never mutate real user home files in tests.

## Local Workflow

```bash
swift build
swift test
./scripts/build-app.sh
```

## Pull Request Checklist

- [ ] `swift test` passes locally
- [ ] No network calls, telemetry, or external dependencies introduced
- [ ] Any new deletion rule goes through `SafetyGuard.validateDeletion`
- [ ] New CLI flags documented in `README.md`
