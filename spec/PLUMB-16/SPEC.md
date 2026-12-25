# PLUMB-16: The commands

Status: accepted

## Summary

`plumb` has three commands: `check` tells what is found, `fix` mends what can be mended and tells the rest, and `rule` shows what a rule says. This spec gives what they take, what they print and how they exit.

## Motivation

The commands are made for a caller that is another program: a script that runs before a commit, or an agent that has just written a file. It has to tell a repository with something wrong in it from one that was not judged to the end, without reading prose. And whoever is told that a sentence is false has to be able to ask why it is held, and which configuration has it so.

## Rules

### The command line

```
command = "plumb" , ( "--help" | name , "--help" | check | fix | rule ) ;
name    = "check" | "fix" | "rule" ;
check   = "check" , { path | "--json" | plugin } ;
fix     = "fix" , { path | "--allow-untracked" | plugin } ;
rule    = "rule" , { plugin } , [ rule name , { plugin } , [ path , { plugin } ] ] ;
plugin  = "--plugin" , program ;
```

An argument that begins with `-` is an option. `--` may stand once before any argument of a command, and what follows it is a path or a name. `--help` prints how the commands, or the one before it, are called.

The repository is the one git finds from the folder the command is run in: the one whose root is nearest, at that folder or above it.

A `path` is absolute or from the folder the command is run in, and `.`, `..` and a `/` at its end mean what they do to the system. It names a file or a folder of the working tree or an [ignored](../PLUMB-18/SPEC.md) one. A `program` is written as a `path` is and names an executable file, wherever on the system that is: a [plugin](../PLUMB-20/SPEC.md#handing-one-over) of the run.

What does not fit the grammar, a rule name that is no rule's, a path that names neither and a command that needs a repository and is run in none are refused.

### `check`

Prints [the report](../PLUMB-14/SPEC.md), as text, or as JSON with `--json`. It writes to no file. Paths narrow the report.

### `fix`

[Applies the fixes](../PLUMB-15/SPEC.md#how-fixes-are-applied), then prints one line for each file it wrote or could not write, in the order of their places, and after them the report of the repository as it then stands, as text. Paths narrow which fixes are taken and what the report tells, and never the lines of the files. With `--allow-untracked` it writes [untracked files](../PLUMB-15/SPEC.md#untracked-files) too, for which it is refused otherwise.

```
written   = place , ": fixed" ;
unwritten = place , ": unwritten: " , reason ;
```

### `rule`

| written | what it prints |
|---|---|
| `rule` | a line for each rule of [the run](../PLUMB-17/SPEC.md#the-rules-of-a-run), in the order of their names: `name: severity: sentence` |
| `rule <name>` | the name, the severity, the sentence, and what it has of these: the reason, the limitation, the values by [their keys](../PLUMB-4/SPEC.md#the-key-of-a-value) with what the standard gives them, and the examples |
| `rule <name> <path>` | the same, then the [setting in force](../PLUMB-12/SPEC.md#the-setting-in-force) at that path as a configuration would write it, and the place of the configuration that gave it, or that none did. Where the path is ignored, or a custom rule [is not there](../PLUMB-19/SPEC.md#where-it-is-there), it says that nothing is judged there |

`rule <name>` reads no repository where the style or a plugin has the rule. `rule`, and `rule <name>` for any other name, read the configurations of the repository for its [custom rules](../PLUMB-19/SPEC.md), and where they are run in none there are no custom rules. The layout of what `rule <name>` and `--help` print is for reading, and no program is promised it.

### Where it goes

Standard output has what is described here and nothing else. A refusal is on standard error, and standard output is then empty. It is one line for each configuration that does not read, and for anything else one line.

```
refusal = "plumb" , ": " , [ place , [ ":" , line ] , ": " ] , reason ;
```

The place is that of a configuration, with the line where it is known.

### Exit status

| status | when |
|---|---|
| 0 | the command did all it was asked, and for `check` and `fix` the report has no error and nothing unused |
| 1 | everything was judged and written, and the report has an error or something unused |
| 2 | something is unread or could not be written, or the command was refused |

2 comes before 1: a report with an error and something unread is 2. The status is that of the report as printed, narrowed where paths narrowed it. Warnings, unrooted files and ignored files do not reach it.

## Interactions

An executable with another style has the same commands under its own name ([PLUMB-17](../PLUMB-17/SPEC.md#an-executable)).

## Alternatives considered

- **Reading only the paths given.** A sentence about how files relate would be judged on part of them, and would come out true.
- **Fixing only below the folder the command is run in.** The same command line would mean the whole repository to `check` and a part of it to `fix`. `fix .` asks for that part.
- **An option that makes warnings count.** The caller has the report, and says it over that.
- **A status of its own for a command line that does not read.** What a caller has to know is whether the repository was judged. It was not, and the reason is on standard error.

## Notes
