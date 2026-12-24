# PLUMB-8: Subjects

Status: accepted

## Summary

A subject is a thing a sentence can be about. It reads itself from the repository and knows its place. The engine brings those that hold for every language, and a language or a style adds its own the same way.

## Motivation

What rules differ in is what they look at. If that difference is the subject's, then a new thing to look at is one new subject, any number of rules can share the reading of it, and the engine can count what each rule was given without knowing what it is.

## Rules

### What a subject is

A subject is a type that conforms to `Subject`.

| part | what it is |
|---|---|
| `place` | where it stands ([PLUMB-7](../PLUMB-7/SPEC.md#the-place-of-a-subject)) |
| `read(from:)` | from a repository, every subject of this kind in it, and what was [unread](../PLUMB-6/SPEC.md#what-is-unread) |

A subject is read from contents, from other subjects, and from the source roots and the languages, which the repository is made with. It says what is there and not whether it is right. The set of kinds is open.

A kind of subject is read when a rule of the style or a [custom rule](../PLUMB-19/SPEC.md) takes it, once for a repository, whatever the configuration says. Every rule that takes it is handed the same subjects, a custom rule those of them it is about.

### When part of one is unread

A subject of one thing is unread when any of that thing is, and is not handed over in part. A subject gathered from several things, or about how they relate, is read from those that could be read, and the others are unread in the report.

**Note.** What such a subject lacks can hide a finding, and can bring out one that rests on something not being there. A report with something unread in it is not finished, and its exit status says so.

### What the engine brings

| subject | one for each | what it holds |
|---|---|---|
| `File` | file of the working tree | its path, its bytes, and its text where it has one |
| `SourceFile` | file of a [language](../PLUMB-9/SPEC.md) | its path, its source root, its text, and [what the language gives of it](../PLUMB-9/SPEC.md#what-it-gives-of-a-file) |
| `Folder` | folder of the working tree that holds a file at any depth, and the root always | its path, the folder around it, the files and the folders directly in it, and the [source root](../PLUMB-10/SPEC.md) it is in |
| `ModuleGraph` | folder in a source root that has folders directly in it | those folders, and each dependency of a file in one of them on a file in another |

A `ModuleGraph` stands at the folder it is one for. The files of each folder in it are those inside at any depth. A file directly in the folder the graph stands at is in none of its folders and no part of it.

## Interactions

## Alternatives considered

- **Subjects computed by each rule.** One file would be parsed as many times as there are rules about it, and two rules could read it differently.
- **A subject that says what is wrong with it.** The style would then be in the subject, and a second style would need a second one.

## Notes
