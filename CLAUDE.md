# Claude Code Configuration for AIOF Flutter Project

This document configures Claude Code with official Flutter and Dart support.

## Flutter & Dart Plugin Rules

These rules guide Claude Code's behavior when working with Flutter and Dart code.

### Code Generation & Analysis

- Use official Flutter CLI commands for running, building, and testing
- Follow Flutter style guide and effective Dart conventions
- Prefer declarative widget composition over imperative UI manipulation
- Keep widget hierarchy flat and extract custom widgets when complexity increases

### Development Workflow

- Run `flutter pub get` after modifying pubspec.yaml
- Use `flutter analyze` to check code quality
- Run `flutter test` for unit and widget tests
- Use `flutter doctor` to diagnose environment issues

### Dependencies

- Check `flutter pub outdated` before suggesting package updates
- Verify package compatibility with current Flutter version
- Review pubspec.yaml constraints and lock file changes carefully

### Testing & Quality

- Write tests for new features and bug fixes
- Use widget tests for UI components
- Mock dependencies appropriately in unit tests
- Verify tests pass before marking work complete

### Architecture

- Follow the project's established patterns (see [aiof tech decisions](/.claude/projects/-Users-kisanshah-FlutterProject-aiof-aiof/memory/aiof-tech-decisions.md))
- Use provider/Riverpod for state management as configured
- Keep business logic separate from UI
- Structure features by feature/package, not by layer

### Configuration

- Respect Android and iOS configuration in native platforms
- Use environment-specific configurations for different builds
- Document breaking changes in pubspec.yaml or commit messages

### Performance & Optimization

- Use const constructors where possible
- Minimize rebuilds by proper state management
- Profile performance-critical code paths
- Use appropriate image loading and caching strategies

## MCP Servers

Additional context and tools available:
- Official Flutter and Dart documentation
- Analysis tools and linters
- Testing frameworks and utilities

## Project-Specific Notes

This is the AIOF (All In One Fitness) app - a comprehensive fitness tracking application with:
- Workout tracking and planning
- Diet/nutrition tracking
- Progress monitoring
- Social features

See `.claude/projects/-Users-kisanshah-FlutterProject-aiof-aiof/memory/` for:
- `workout-module-roadmap.md` - detailed implementation phases
- `aiof-tech-decisions.md` - architectural decisions
- `next-phase-plan.md` - current development roadmap
