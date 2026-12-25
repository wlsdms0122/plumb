# PLUMB-10: Source roots

Status: accepted

## Summary

A source root is the folder of one unit of a program, such as a target of a package, whose inside the repository arranges by its own concepts. A repository declares them, and a source file that stands in none is told in the report.

## Motivation

Some folders are arranged by a tool, such as the folder of a manifest or of a continuous integration service, and some by whoever designed the code. A sentence about how folders are arranged holds only in the second, and nothing in a folder says which it is. Guessed wrong, half a repository would go unjudged and look clean.

## Rules

### Declaring one

`source_roots` in a [configuration](../PLUMB-11/SPEC.md) is an array of patterns. A pattern is [an exception's](../PLUMB-13/SPEC.md#the-place-of-an-exception) and no content's place. Each folder of the working tree that one matches is a source root, so `package/Sources/*` makes one of every folder directly in `package/Sources`, and `package/Sources` makes one of that folder alone.

Each source root is one unit of the program, and a language [settles dependencies](../PLUMB-9/SPEC.md#what-it-gives-of-a-file) inside one. A place is **in a source root** when it is [under](../PLUMB-7/SPEC.md#under-a-place) one, so the source root is in itself. The source root of a place in several is the innermost.

A repository that declares none has none. The engine does not look for them.

### What stands outside

A source file in no source root is **unrooted**. It is read and judged as any source file is, but it has no dependencies and is in no [`ModuleGraph`](../PLUMB-8/SPEC.md#what-the-engine-brings). A `Folder` outside every source root is there and says so, for a rule on how folders are arranged to pass it by. [The report](../PLUMB-14/SPEC.md) names each unrooted file.

Being unrooted is no fault: a manifest at the top of a package is a source file and belongs to no source root.

## Interactions

## Alternatives considered

- **Finding them from the layout of a known build system.** The engine would know a language, and a repository laid out otherwise would be told nothing.
- **Judging every folder.** A folder a tool arranged would be found wrong in each repository, and each would make an exception of the same places.

## Notes

**Note.** A pattern takes in the unit that is added later. A list of folders would leave it out until somebody remembered to write it.
