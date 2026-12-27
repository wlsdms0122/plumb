# PLUMB-20: Plugins

Status: accepted

## Summary

A plugin is a program that judges a repository by rules of its own: a whole style, or the few that one repository adds. Whoever runs a command hands it over, the command asks it which rules it has and what they find, and from there on they are rules of the run like any other. This spec gives what a plugin is, how it is handed over and what is said between the two.

## Motivation

A sentence that turns on syntax, on how files relate, or on a format of one product takes a program. If that program were built around the commands, each style would be another `plumb`: a repository that follows a style and adds rules of its own would need a third built of both, it would have to be built anew whenever either moves, and what is written to call `plumb` would call none of them. What is particular to a style is its rules alone, so they are what whoever holds it should have to build.

## Rules

### What a plugin is

A plugin is an executable that answers [the exchange](#the-exchange). It has a name, spelled as a [rule name](../PLUMB-2/SPEC.md#the-description) is, and rules, each a [rule](../PLUMB-2/SPEC.md) with all that one is held to.

A [style](../PLUMB-17/SPEC.md#a-style) makes a plugin as it makes an executable, and then the exchange is taken care of and the rules are held to their examples in a test, as [any style's](../PLUMB-17/SPEC.md#holding-a-style). The languages of that style read what the plugin's rules are about, and nothing else. A plugin may also be written in another language, against the exchange.

### Handing one over

[`--plugin`](../PLUMB-16/SPEC.md#the-command-line) gives a command the path of a plugin, once for each. Its rules are then among [those of the run](../PLUMB-17/SPEC.md#the-rules-of-a-run). The command is refused where two plugins have one name, and where a rule of a plugin has the name of a rule of the style or of another plugin.

A command starts no program but `git` and the plugins it is handed. What a repository says names a plugin and never where one is.

**Note.** Judging a repository somebody else wrote would otherwise run what they put in it.

### Asking for one

`plugins` in a [configuration](../PLUMB-11/SPEC.md) is an array of strings, each the name of a plugin the repository is judged with. It stands in any configuration, and [what they all name holds together](../PLUMB-12/SPEC.md#what-adds-up). A configuration that names one the command was not handed is refused. A plugin that is handed over and named nowhere is taken in all the same.

**Note.** Without its plugins the repository would be judged by some of its rules or by none, and the report would look like a whole one.

### The exchange

There are three questions: [`describe`](#describe), [`settings`](#settings) and [`judge`](#judge). For each the command starts the plugin once, with no argument, at the root of the repository, or in the folder the command is run in where there is no repository, and in the command's environment without the variables whose names begin with `GIT_`. It writes one JSON object in UTF-8 to the plugin's standard input and closes it. The plugin writes one to its standard output and ends with status 0. Nothing is kept from one question to the next.

Every object of the exchange has `version`, the number `1`, and a question has its name under `question`. A plugin asked in a version or a question it does not know ends with a status other than 0. A key that is not among those given here is passed over, and one that may be left out is marked with `?` and counts as left out where its value is `null`.

| key | value, wherever it stands |
|---|---|
| `path`, `place`, `folder` | a string, spelled as [PLUMB-7](../PLUMB-7/SPEC.md#the-spelling) has it, from the root of the repository |
| `rule`, `name` | a string, a [rule name](../PLUMB-2/SPEC.md#the-description) |
| `sentence`, `limitation`, `reason`, `message`, `text` | a string. In a `reason` that is not of a rule, and in a `message`, a line feed counts as a space |
| `severity` | `"error"` or `"warning"` |
| `line`, `start`, `end`, `read`, `judged` | a whole number |
| `enabled` | `true` or `false` |

**Note.** The variables of `git` are those it hands a hook, and a plugin that asks `git` something would be told of another repository by them.

**Note.** A plugin is waited for however long it takes. How long is too long depends on the machine, and whoever runs the command can end it.

### `describe`

Asks which rules the plugin has. It is asked of every plugin before a configuration is read, and has no key beside those of every question.

| key of the answer | value |
|---|---|
| `name` | the plugin's name |
| `rules` | an array of `{ name, sentence, reason?, limitation?, severity, values, examples }`. What is not given below is what [the description](../PLUMB-2/SPEC.md#the-description) of the rule has |

| key | value |
|---|---|
| `values` | an array of `{ key, standard? }`, one for each [value](../PLUMB-4/SPEC.md) of the rule. `key` is a string, its key. `standard` is a string, what the standard gives it as it would stand after the `=` in TOML, and is there for every value of the rule or for none |
| `examples` | an array of `{ files, contents?, configuration?, findings, fixed? }`, one for each [example](../PLUMB-5/SPEC.md) |
| `files`, `fixed` | an object of a string, the text, under the path of each file |
| `contents` | an array of strings, each content as a reader is shown it |
| `configuration` | a string, the text of it |
| `findings` | an array of `{ place, line? }` |

### `settings`

Asks which settings the plugin does not take. It is asked with what is asked [last](../PLUMB-11/SPEC.md#what-is-refused) of the configurations, of each plugin that has a rule one of them gives values.

| key | value |
|---|---|
| `settings`, of the question | an array of `{ rule, folder, values }`, one for each setting that gives values to a rule of the plugin. `folder` is that of the configuration. `values` is a string, a TOML document that holds the keys of the setting and nothing else |
| `refused`, of the answer | an array of `{ rule, folder, reason }`, one for each of them that the rule does not accept |

The values are as the configuration writes them, so a path among them is from `folder`.

What `describe` tells, the command does not ask. It refuses a setting that has a key the rule does not have or lacks one it has, that has a value of no type [a value may be](../PLUMB-4/SPEC.md#what-a-value-is), that enables a rule with no standard, and that gives values to a rule with none.

### `judge`

Asks what the rules find.

| key of the question | value |
|---|---|
| `files` | an object, under the path of each file of the [working tree](../PLUMB-6/SPEC.md#the-working-tree) its text, a string, or `null` where it has none or could not be read |
| `unread` | an array of `{ place, reason }`, what was [unread](../PLUMB-6/SPEC.md#what-is-unread) of the working tree |
| `source_roots` | an array of the path of each [source root](../PLUMB-10/SPEC.md) |
| `settings` | an array of `{ rule, folder, enabled?, values? }`, one for each [setting](../PLUMB-11/SPEC.md#a-setting) of a rule of the plugin. `enabled` is there for a setting of that key, and `values`, as in [`settings`](#settings), for one of values |

What stands in `files` is what every other rule of the run is judged on, and the plugin judges the same. A rule about the bytes of a file that has no text reads them at its path.

**Note.** Such a file may have changed since the command read it. Handing over the bytes would write out every picture and every film of a repository for each question, and no fix is made in them.

A rule about another [content](../PLUMB-6/SPEC.md#contents) has the plugin read that content itself, at the root of the repository it is started in. The command knows nothing of it but the places of what is found there.

Of what the settings say, [the one in force](../PLUMB-12/SPEC.md#the-setting-in-force) at the place of each subject holds for it.

| key of the answer | value |
|---|---|
| `rules` | an array of `{ rule, read, judged, findings, unread }`, one for each rule of the plugin |
| `unrooted` | an array of the path of each source file of the plugin's languages that is [in no source root](../PLUMB-10/SPEC.md#what-stands-outside) |

| key | value |
|---|---|
| `read`, `judged` | the counts [the report](../PLUMB-14/SPEC.md#what-each-rule-judged) has for the rule |
| `findings` | an array of `{ place, line?, message, fix? }`. Those that an [exception](../PLUMB-13/SPEC.md) hides are among them |
| `fix` | `{ path, edits }`, a [fix](../PLUMB-15/SPEC.md#what-a-fix-is). `edits` is an array of `{ start, end, text }`: `text` stands in place of the run between `start` and `end`, each the number of Unicode scalar values in the text of the file before it |
| `unread` | an array of `{ place, reason }`: what could not be read of the subjects of the rule and of what they are read from. One that the question has under `unread` is among them where a subject of the rule would be read from it. While there is any, no exception for the rule is [unused](../PLUMB-13/SPEC.md#one-that-hides-nothing) |

What a plugin has unread and unrooted is in the report with what the command has, each once.

This is asked each time the repository is judged: once for `check`, and for [`fix`](../PLUMB-15/SPEC.md#how-fixes-are-applied) in every round, with the texts of that round.

### A plugin that does not answer

The command is refused, and says which plugin and why, where

- the plugin does not start, or ends with a status other than 0 or by a signal;
- what it wrote is no JSON object, lacks a key that is required, or has one that holds something else than is given here;
- `describe` has a rule that a [style](../PLUMB-17/SPEC.md#a-style) is refused for;
- `settings` refuses a setting it was not asked about;
- `judge` has a rule that `describe` did not, has one twice, or lacks one;
- a finding is [none](../PLUMB-2/SPEC.md#a-finding), or its fix is [none](../PLUMB-15/SPEC.md#what-a-fix-is).

A plugin that ends otherwise than with status 0 gives the reason itself: the first line of its standard error with something in it other than [white space](../PLUMB-7/SPEC.md#characters), what is not UTF-8 in it replaced by U+FFFD. Where there is none, the reason is `status <n>` or `signal <n>`. What a plugin that ends with status 0 writes to its standard error is passed over.

A question is put to the plugins in the order they are handed over, and the first that does not answer is the one the refusal names, whatever another found or refused and whatever is wrong in a configuration.

**Note.** The answer does not say where the subject of a finding stands, so the command cannot tell whether a fix edits [the file it may](../PLUMB-15/SPEC.md#what-a-fix-is). That is the plugin's to hold.

### What it is held to

What a plugin finds rests on what a rule's findings [may rest on](../PLUMB-2/SPEC.md#what-a-rule-reaches), and the report [depends on](../PLUMB-1/SPEC.md#what-a-report-depends-on) nothing more for having been made with one.

**Note.** The command has no way to hold a program to this. Whoever hands a plugin over vouches for it.

## Interactions

[`rule`](../PLUMB-16/SPEC.md#rule) shows the rules of the plugins it is handed. Where it reads the configurations it asks `settings` as `check` does, since they do not read where a setting is refused, and it never asks `judge`.

A [custom rule](../PLUMB-19/SPEC.md) is for a sentence that a line of text tells, and a plugin for every other.

## Alternatives considered

- **Building the rules a repository holds when it is judged.** Checking a repository would run what is in it, and the report would rest on what the machine builds with.
- **Loading a library into the command.** The library and the command would have to be built by one compiler with one version of everything they share.
- **Finding a plugin by its name on the machine.** Which program that is would be the machine's to say, and the caller would not see it.
- **Leaving the plugin to read the files.** A file saved in between would be judged in two states, and a fix would be counted in one text and written into another. Every round of `fix` would have to say beside it what it had changed.
- **A binary format for the exchange.** What is said is small beside the files themselves, and JSON is read by every language a plugin may be written in.
- **Asking the plugin only what a file's syntax is.** A plugin would then give subjects and the rules would still have to be built into the command.

## Notes

**Note.** Every text of the repository is written out for each plugin and each round, and each plugin parses for itself what another, or a style in the command, has parsed too.
