# Development

## Guidelines

* run tests
* no warning (`dart analyze --fatal-infos`)

```
# quick run before commiting
dart format .
dart analyze --fatal-infos .
dart test
```

## Browser and node test

```
dart test -p chrome

# full test in one
dart test -p chrome -p firefox -p vm
```

## Use the git version

```
dependency_overrides:
  process_run:
    git:
      url: https://github.com/tekartik/process_run.dart
      path: packages/process_run
```

### Publishing

     dart pub publish

Post publish

    git tag vX.Y.Z
    git push origin --tags
