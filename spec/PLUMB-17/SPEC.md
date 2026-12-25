# PLUMB-17: Laying a style on the engine

Status: accepted

## Summary

A style is a value: a list of languages and a list of rules. An executable is the commands given one. plumb is the commands with its owner's style, and whoever wants another writes a style and builds an executable around it.

## Motivation

A repository has sentences of its own beside those of the style it follows, such as the format of a file only it has. If the only way to add one were to change plumb, each such sentence would come to stand in everyone's style. And whoever holds other sentences altogether would have to begin with an engine.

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

### The rules of a run

A run judges by the rules of the style its executable was given, those of the [plugins](../PLUMB-20/SPEC.md) it is handed, and the [custom rules](../PLUMB-19/SPEC.md) of the repository. No two of them have one name. Wherever a rule came from, a setting, an exception, the report and a fix treat it alike.

### Holding a style

A style is held by its examples: each rule of it is judged on each of [its examples](../PLUMB-5/SPEC.md#what-an-example-holds-the-rule-to), and one that does not hold is told with the rule it belongs to. Whoever builds a style can ask this of it in a test, for all of its rules at once.

## Interactions

A configuration names the rules it was written for, and a run refuses [one that is not there](../PLUMB-11/SPEC.md#what-is-refused). So a repository written for another style is told so rather than judged by half of it.

## Alternatives considered

- **A style that is all a plugin's.** The commands would come with no rules, and whoever runs them would have to have the style's program beside them.

## Notes
