# PLUMB-9: Languages

Status: accepted

## Summary

A language is how the files of one programming language become the source files every rule can read. Rules that need no more than that hold for every language, and a language adds subjects of its own for those that do.

## Motivation

That a comment is written in English, that folders do not depend on each other in a circle, that a file is named after what it declares: none of these is about one language. Written against the syntax of one, each would be written again for the next.

## Rules

### What a language is

| part | what it is |
|---|---|
| extensions | the file name extensions of its files, each what follows the last `.` of a name |
| reading a file | from the text of one file, its comments, its declarations and what it refers to |
| reading a unit | from all the files so read in one [source root](../PLUMB-10/SPEC.md), the dependencies of each |

A file belongs to the language that has its extension, and a file whose extension no language of the style has is no source file.

A file that is not text, or whose text does not parse from beginning to end, is [unread](../PLUMB-6/SPEC.md#what-is-unread). Nothing that is wrong with another file makes it so.

### What it gives of a file

| part | what one is | what it holds |
|---|---|---|
| comment | a block comment, or the line comments with one marker on lines that follow each other and hold nothing else. A line comment after code is one by itself, and so is a line the language reads as a heading | whether it is of lines or a block, whether it documents what follows it, its first line, and its lines, as written and without their markers |
| declaration | a name the file introduces. Which there are is the language's to say | the name, what the language calls such a thing, and the line of the name |
| dependency | a place in the file that refers to another file of its source root | the file it reaches, the name it is reached by, and the line |

A dependency is given where the texts of the source root settle which file is meant, and where they do not, none is given. A file in no source root has none. A rule that takes dependencies says in its [limitation](../PLUMB-2/SPEC.md#the-description) what this leaves unseen.

**Note.** A dependency that is not there would have a rule call a sound place wrong, with certainty.

### Subjects of its own

What only this language has, such as its syntax, is given by [subjects](../PLUMB-8/SPEC.md) that come with the language. A rule that takes one is a rule about that language.

### Adding one

A language is added by adding it to a style. Neither the engine nor another language is changed.

## Interactions

## Alternatives considered

- **One syntax tree for every language.** It would hold what the languages share and lose what the rules of each are about.
- **Telling a language by what a file holds.** Which files were read would turn on a guess about each.
- **Settling dependencies over the whole repository.** Two units may each declare one name, as two targets may, and neither would then be settled.

## Notes
