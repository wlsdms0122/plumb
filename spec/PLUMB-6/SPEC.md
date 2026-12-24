# PLUMB-6: The repository and its contents

Status: accepted

## Summary

A repository is what can be read from one at one moment, as contents. The engine brings one content, the working tree. Another, such as the history, is added without changing the engine. What cannot be read is told, and what does not rest on it is still judged.

## Motivation

What a style has something to say about does not end with files. How a commit is titled is as much a sentence as how a type is named, and both are there to be read. An engine that takes a repository to be its files would have to be opened again for each new thing to read, and each rule about the new thing would reach for it in its own way.

## Rules

### Contents

A repository is a set of contents. A content is one body of things that can be read from a repository without running it.

| part | what it is |
|---|---|
| word | what its [places](../PLUMB-7/SPEC.md#the-spelling) begin with. The working tree has none, since its places are paths |
| reading | from the folder of the repository, the content whole, or why it cannot be read |

The set is open: a content the engine does not know is added by whoever knows it, and the engine is not changed. A content whose word another that was read before it has is unread, and the reason says so.

A repository is made from a folder on a disk, or from contents that are handed over already read. No subject and no rule can tell which.

### Reading once

A repository reads a content when something first asks for it, and never again. What was read is kept and is what everything sees, so all rules judge one moment, but that a [plugin](../PLUMB-20/SPEC.md#judge) reads the bytes of a file with no text itself, and the cost is one reading of each content however many rules there are. A repository with a changed file in it is another repository.

### The working tree

The working tree is the content the engine brings: the files of the repository as they stand on the disk. A file is in it when a row with a yes holds for it and no row with a no does.

| what | in the working tree |
|---|---|
| a file git tracks | yes, with the bytes it has on the disk |
| a file git neither tracks nor ignores | yes |
| a file git tracks that is not on the disk | no |
| git's own folder | no |
| a symbolic link | no. What it reaches is in the tree by its own path, or is outside the repository |
| anything in a repository inside this one, a submodule or not | no. It is a repository of its own |
| a file that a configuration [ignores](../PLUMB-18/SPEC.md) | no |

What git ignores is what git says it does, with all it is told on that machine.

**Note.** What git is told on one machine alone decides only about files it does not track, which are the files that machine added.

A file is its path and its bytes. It has a text when its bytes are UTF-8, and the text is all of them, a byte order mark included. A file that is not text is in the working tree like any other.

The root of the repository is the top folder of its working tree.

### What is unread

Something is **unread** when it was asked for and could not be read: a file the system does not give, a folder it does not list, a source its language cannot read, a content that fails whole. What is unread is told in [the report](../PLUMB-14/SPEC.md) with its place and the reason, which is one line of text.

A file whose path is not UTF-8 is unread, at the innermost folder above it whose path is. So is a file whose path is [the same](../PLUMB-7/SPEC.md#characters) as another's.

What is unread takes nothing else with it: every subject that [can be read without it](../PLUMB-8/SPEC.md#when-part-of-one-is-unread) is judged.

For the working tree this is not so, since the configuration is in it: a repository whose files git does not list is refused.

## Interactions

## Alternatives considered

- **Every file under the folder.** What a build leaves behind would be judged.
- **Only what is committed.** A place would be pointed at after it was committed, when a guide is least use.
- **Stopping at the first thing that cannot be read.** One broken file would hide everything there is to say about the rest.

## Notes
