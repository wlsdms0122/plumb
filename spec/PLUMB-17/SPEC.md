# PLUMB-17: Laying a style on the engine

Status: accepted

## Summary

A style is a value: a list of languages and a list of rules. It reaches a repository in a plugin, which `plumb` is handed, or in an executable built around it. `plumb` itself is the commands with an empty style, so every rule it judges by was handed to it or is the repository's own.

## Motivation

Whoever runs `plumb` holds sentences of their own, and a repository has some beside those, such as the format of a file only it has. If a command came with a style, everyone would be judged by what its author holds, and each sentence added to it would stand in everyone's. And whoever holds other sentences altogether would have to begin with an engine.

## Rules

### A style

A style is a `Style`, a value of two lists.

| part | what it is |
|---|---|
| languages | the [languages](../PLUMB-9/SPEC.md) whose files are source files |
| rules | the [rules](../PLUMB-2/SPEC.md), each as its type |

A style may take the rules and languages of another and add to them. Rules, subjects, contents and languages from anywhere stand in it alike, and the engine does not tell which came with it.

A style is refused when two of its rules have one name, when a name is not a [rule name](../PLUMB-2/SPEC.md#the-description), when a value of a rule has no key or [one it may not have](../PLUMB-4/SPEC.md#the-key-of-a-value), or when two of its languages have one extension. It is refused before a repository is read. What only judging can show of a style, [a finding](../PLUMB-2/SPEC.md#a-finding) or [a fix](../PLUMB-15/SPEC.md#what-a-fix-is) that is none, is refused when it is met.

### An executable

An executable is the [commands](../PLUMB-16/SPEC.md) given a style. It has its own name, which stands where `plumb` does on the command line, and in everything else the commands are the same: what they take, what they print, how they exit, and `plumb.toml` as the file they read.

`plumb` is the executable whose style has no language and no rule.

### The rules of a run

A run judges by the rules of the style its executable was given, those of the [plugins](../PLUMB-20/SPEC.md) it is handed, and the [custom rules](../PLUMB-19/SPEC.md) of the repository. No two of them have one name. Wherever a rule came from, a setting, an exception, the report and a fix treat it alike.

A run may have no rule. It is not refused: the repository was judged by all that was asked for, which was nothing, and [the report](../PLUMB-14/SPEC.md#as-text) says by how many rules. A configuration that [asks for a plugin](../PLUMB-20/SPEC.md#asking-for-one) the command was not handed is refused all the same.

### Holding a style

A style is held by its examples: each rule of it is judged on each of [its examples](../PLUMB-5/SPEC.md#what-an-example-holds-the-rule-to), and one that does not hold is told with the rule it belongs to. Whoever builds a style can ask this of it in a test, for all of its rules at once.

## Interactions

A configuration that names [a rule or a plugin that is not there](../PLUMB-11/SPEC.md#what-is-refused) is refused. So a repository whose configuration names one of another style is told so rather than judged by half of it. Where it names neither, the number of rules in the report is what tells.

## Alternatives considered

- **A `plumb` with a style in it.** It would judge with nothing beside it, where one with none needs the program of a style to be there and to be handed over at every run. But it would be the tool of whoever holds that style, and any other style would be a guest in it: a rule named as one of its own is would be refused, and nobody could leave its own out.
- **Refusing a run with no rules.** Nothing would be missing that anyone asked for, and a repository could not begin with a configuration alone.

## Notes
