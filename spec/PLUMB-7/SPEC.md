# PLUMB-7: Places

Status: accepted

## Summary

A place is the name of something in a repository. Subjects stand at places, findings point at them, and configurations and exclusions are written against them, so all of these use one spelling.

## Motivation

A finding has to say where, an exclusion has to say the same where, and whoever reads the report has to be able to go there. If each had a spelling of its own, none could be held against another.

## Rules

### The spelling

```
place   = path | content ;
path    = "." | [ "./" ] , name , { "/" , name } ;
content = word , ":" , { character } ;
word    = letter , { letter | digit | "-" } ;
letter  = "a" | … | "z" ;
digit   = "0" | … | "9" ;
```

| form | what it names |
|---|---|
| `.` | the folder paths are from |
| a path | a file or a folder of the working tree. Each `name` is that of a folder or file on the way to it: characters other than `/`, and not `.` or `..`. The `./` is written when the first name begins with a `word` and a `:`, and only then. It is no name |
| a content's place | something in a [content](../PLUMB-6/SPEC.md#contents) other than the working tree, such as `commit:1a2b3c4`. The `word` is the content's own, and what follows is the content's to spell. With nothing after the `:`, it is the content as a whole |

A path is from the root of the repository, and one written in a configuration is from the folder the configuration stands in.

### Characters

A character is an extended grapheme cluster of Unicode. Two are the same when they are canonically equivalent, so a name is the same name however its accents or syllables are composed, and a small letter is not its capital. What is put in order is ordered by its bytes in UTF-8. White space is space, tab and carriage return.

This holds for every name, place and text that a spec compares.

### Lines

A finding at a line gives the line's number, counted from 1. A line ends at a line feed, and what follows the last one is a line, empty or not.

### The place of a subject

A subject of one file, one folder or one thing of another content stands at the name of it. A subject gathered from several stands at the innermost place that holds all it is made of: a type and its extensions in one file at the file, and the same in two files at the folder that holds both. What a subject only refers to is not what it is made of.

### Under a place

A path is **under** another when it is the same path or names something inside it, at any depth. Every place that is not a path is under the root and under no other path.

## Interactions

How several places are written at once is [PLUMB-13](../PLUMB-13/SPEC.md#the-place-of-an-exclusion)'s.

## Alternatives considered

- **Paths from where the command is run.** One repository would have a different report in each of its folders.
- **A column beside the line.** The message says what on the line is meant, and an exclusion that held a column would break at the first edit of the line.
- **Comparing names by their bytes.** A name typed into a configuration would miss a file whose name one system stores composed and another does not, and the two look alike.

## Notes
