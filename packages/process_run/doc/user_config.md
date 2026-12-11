# User config paths and variables

When running dart script from an IDE where you might not always (or want to) control the user environment variables
and binary paths.

You can set a global environment in an external file that will called the **User environment file** a `env.yaml` file in 
YAML format located

- `~/.config/tekartik/process_run/env.yaml` on Mac/Linux
- `%APPDATA%\tekartik\process_run\env.yaml` on Windows.

You might want to get a password to use as a parameter and have a path available to find the proper executables.

You can edit the environment file on Mac/Linux/Windows using the following
command:

```
ds env edit
```

(`ds` is the command line of process_run, see [ds](shell_bin_info.md); from a project
depending on process_run: `dart run process_run:ds env edit`).

## Add a binary path

`env.yaml`:
```yaml
path:
  - ~/.android/bin
  - ~/.firebase/tools/bin
  - /home/user/Apps/bin
```

These paths are prepended to the system paths (`PATH`) to find the executables of the
commands.

## Add environment variables

`env.yaml`:
```yaml
var:
  ANDROID_TOP: ~/.android
  FLUTTER_BIN: ~/.flutter/bin
  MY_PROJECT_ID: WKDL_456_Q
```

These variables are added to the environment of every `Shell()` (and of the `run`
methods): the commands it runs see them, no `environment` argument needed. They are also
available in the `userEnvironment` map.

## Add aliases

`env.yaml`:
```yaml
alias:
  qr: /path/to/my_qr_app
  hello: echo Hello
```

An alias is resolved when the command executable (the first word of the command
line) matches its name, the alias arguments being prepended to the command
arguments. `await run('hello World')` (or `ds run hello World`) runs
`echo Hello World`.

An alias can refer to another alias. Like in bash, a given alias is only
expanded once, so `ls: ls --color` does not loop forever.

## Sample file

`~/.config/tekartik/process_run/env.yaml`:
```yaml
path:
  - ~/.android/bin
  - ~/.firebase/tools/bin
  - /home/user/Apps/bin
var:
  ANDROID_TOP: ~/.android
  FLUTTER_BIN: ~/.flutter/bin
  MY_PROJECT_ID: WKDL_456_Q
```

## Global configuration

The location of the files can be overridden with these environment variables (in the
process environment, or in a `ShellEnvironment` given to a `Shell`, for example in tests):

| Variable | Overrides |
| --- | --- |
| `TEKARTIK_PROCESS_RUN_USER_ENV_FILE_PATH` | the user env file path |
| `TEKARTIK_PROCESS_RUN_LOCAL_ENV_FILE_PATH` | the local env file path, relative to the current directory (default `.local/ds_env.yaml`) |
| `TEKARTIK_PROCESS_RUN_USER_HOME_PATH` | `userHomePath` |
| `TEKARTIK_PROCESS_RUN_USER_APP_DATA_PATH` | `userAppDataPath` |