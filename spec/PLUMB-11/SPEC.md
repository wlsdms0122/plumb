# PLUMB-11: The configuration

Status: accepted

## Summary

A repository says its own part in a file named `plumb.toml`: the files to pass over, its source roots, the setting of a rule, where a rule does not hold, rules of its own, and the plugins it is judged with. This spec gives the file whole. Nothing in it is passed over: what the engine does not know, it refuses.

## Motivation

A misspelled rule in a file that disables rules leaves the rule enabled, and one in a file that gives values leaves the rule unjudged. Both look like a file that works. And an exception with no reason written down cannot be told from one somebody forgot.

## Rules

### The file

A configuration is a file of the working tree named `plumb.toml`, in any folder. Its text is TOML 1.0. A repository may have none.

| key | type | what it holds |
|---|---|---|
| `ignored` | array of strings | each a pattern of [files to pass over](../PLUMB-18/SPEC.md#naming-them) |
| `source_roots` | array of strings | patterns of the [source roots](../PLUMB-10/SPEC.md) |
| `rules` | table | under the name of a rule, its [setting](#a-setting) |
| `exceptions` | array of tables | [exceptions](../PLUMB-13/SPEC.md#the-form) |
| `custom_rules` | table | under the name of each, a [custom rule](../PLUMB-19/SPEC.md#the-form) |
| `plugins` | array of strings | the names of [plugins](../PLUMB-20/SPEC.md#asking-for-one) |

Each key may be left out, and there is no other. The tables here give what the file holds, and any way TOML has of writing the same is the same configuration.

```toml
ignored = ["package/Sources/Generated/**"]
source_roots = ["package/Sources/*", "package/Tests/*"]

[rules.first-rule]
enabled = true

[rules.second-rule]
limit = 8

[rules.third-rule]
enabled = false
reason = "the layout here is a generator's"

[[exceptions]]
rule = "fourth-rule"
path = "package/Sources/Parser/**"
reason = "the names are the grammar's"
```

### A setting

A setting is a table of one of these forms.

| setting | what the table holds | what the rule does where it is in force |
|---|---|---|
| enabled | `enabled` alone, the boolean `true` | judges with the [standard](../PLUMB-4/SPEC.md#the-standard). Refused for a rule that has none |
| values | the rule's values, each under [its key](../PLUMB-4/SPEC.md#the-key-of-a-value) | judges with these values. Refused for a rule that has no values |
| disabled | `enabled`, the boolean `false`, and `reason`, a string that says why | judges nothing |

The forms do not mix: a table that holds `enabled` or `reason` holds no value of the rule.

A reason is a string with something in it other than [white space](../PLUMB-7/SPEC.md#characters).

A rule that no configuration sets judges as [its standard](../PLUMB-4/SPEC.md#the-standard) has it. `enabled = true` is how a rule that a folder above disabled, or gave values, is brought back to its standard.

### What is refused

A configuration that does not read is refused, and with it the run: nothing is judged and nothing is written, since what holds in its folder is not known. It does not read when

- it has no text, its text is not TOML, or a NUL is in the text or in a string it writes;
- it is not of the form above, an exception in it is not of [an exception's](../PLUMB-13/SPEC.md#the-form), or a custom rule is not of [a custom rule's](../PLUMB-19/SPEC.md#the-form): a key is there that the form does not have, one it requires is missing, or what a key holds is of another type or not of the grammar or the condition given for it;
- it names a rule that is none of the style's, of a plugin's the command is handed, and of the [custom rules that are there for it](../PLUMB-19/SPEC.md#where-it-is-there);
- it names a plugin the command is not handed;
- an exception or a custom rule in it has [a regular expression that does not read](../PLUMB-19/SPEC.md#the-regular-expression);
- a custom rule in it has [a name that is taken](../PLUMB-19/SPEC.md#its-name) or [an example that does not hold](../PLUMB-19/SPEC.md#its-examples);
- a setting is one its rule does not take, a value of the rule is missing, or its values are ones the rule does not accept;
- a pattern of source roots matches no folder of the working tree.

Whether the values of a setting are of their types and ones the rule accepts, whether a pattern of source roots matches a folder, and whether two configurations give a custom rule one name are asked last, together, when every configuration has been read and none is refused for anything else. A configuration that names a plugin the command is not handed is refused for that, whatever else is wrong in it.

[A refusal](../PLUMB-16/SPEC.md#where-it-goes) names each file that does not read once, with one thing that is wrong in it, in the order of their places.

**Note.** A key or a table written twice is not TOML, so a rule has one setting in a file with nothing more said here.

## Interactions

Which setting is in force at a place is [PLUMB-12](../PLUMB-12/SPEC.md)'s.

## Alternatives considered

- **Comments in the code that disable a rule.** A folder has nowhere to put one, and a comment says what is true of the code and not how a tool should look at it.
- **A table of its own for the values, inside the rule's.** Every rule would be written one level deeper to leave two words free, and those words can be kept from values instead.
- **A list of the rules that are disabled, beside the settings.** One rule could then stand in both.
- **Judging the rest when one configuration does not read.** What was judged under its folder would have been judged by other rules than the repository asked for.

## Notes
