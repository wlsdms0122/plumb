# PLUMB-19: Custom rules

Status: accepted

## Summary

A configuration may write a rule of its own: a regular expression that no line of certain files matches. It is a rule like any other, with a name and a severity, and it is for a sentence that can be told from the text of a line.

## Motivation

A repository holds sentences that no style of others does: a function it has wrapped and calls no longer, a word it has given up, a host its links do not point to. Each is told from one line of text, and each belongs in the repository that holds it. With a style alone, holding one means writing it in Swift and building a program for it, which is much to ask for one line of text. And that program is another `plumb`: the one everybody already runs cannot be told the sentence at all.

## Rules

### The form

`custom_rules` in a [configuration](../PLUMB-11/SPEC.md) is a table. Under the name of each custom rule is a table of these and no other key. One that may be left out is marked with `?`.

| key | type | what it holds |
|---|---|---|
| `severity` | string | `"error"` or `"warning"`, as [PLUMB-3](../PLUMB-3/SPEC.md) has them |
| `path` | string | which files it is about, an [exception's pattern](../PLUMB-13/SPEC.md#the-place-of-an-exception) and no content's place |
| `regex` | string | the [regular expression](#the-regular-expression) that no line of them matches |
| `message` | string | the [message](../PLUMB-2/SPEC.md#a-finding) of its findings |
| `reason?` | string | why the repository holds the sentence |
| `found_in?` | array of strings | lines the regular expression matches |
| `not_found_in?` | array of strings | lines it does not match |

```toml
[custom_rules.no-print]
severity = "error"
path = "package/Sources/**"
regex = '\bprint\('
message = "this is printed and not logged; write it with `Logger`"
reason = "what is printed is lost where nobody watches the terminal"
found_in = ['print("ready")']
not_found_in = ['logger.info("ready")']
```

`message` and `reason` have something in them other than [white space](../PLUMB-7/SPEC.md#characters), and neither they nor a line of the examples has a line feed in it.

### What it judges

A custom rule takes [`File`](../PLUMB-8/SPEC.md#what-the-engine-brings). It is about each file whose path `path` matches from the folder of the configuration that writes the rule, but for that configuration. It judges those that have a text.

It has a finding at each [line](../PLUMB-7/SPEC.md#lines) of such a file that the regular expression matches, one however often it matches there, with `message` and no fix.

Its sentence is ``No line of a file at `<path>` matches `<regex>`.``, with `path` as it is written from the root of the repository. Its limitation is `The configuration that writes it is not looked at, and nor is a file that has no text.`

**Note.** The configuration that writes the rule may hold lines it finds, its examples among them.

**Note.** A regular expression knows text and not a language: it matches in a comment and in a string as it does in code. A sentence that turns on the difference is a [plugin's](../PLUMB-20/SPEC.md).

### The regular expression

It is one that Swift's `Regex` reads from a string, and it means what it means there with the word boundary `simple` and no other option set. One that does not read is refused.

It matches a line when it matches any part of it. It is held against the line alone, without the line feed that ends it and without a carriage return at its end.

**Note.** `simple` has `\b` stand where a letter, a digit or a `_` meets something else, as most regular expressions have it. The default of `Regex` goes by the words of a language and finds no boundary in `Swift.print`.

**Note.** Which expressions read is for the `Regex` plumb runs with to say, which on macOS is the system's. One that is refused on an older system may be read on a newer one.

### Its examples

Each line of `found_in` is matched as a line of a file is, and none of `not_found_in` is. A configuration in which one is not so is refused, and the refusal names the line.

**Note.** A regular expression that finds nothing looks like a sound repository. An example tells the two apart, and it is held at every run since nothing else holds it.

### Its name

The name is a [rule name](../PLUMB-2/SPEC.md#the-description) that no other rule of [the run](../PLUMB-17/SPEC.md#the-rules-of-a-run) has. Where a rule of the style or of a plugin has it, the configuration is refused. Where custom rules of several configurations have one name, each of those configurations is refused.

### A rule like any other

A custom rule has no values, and its standard is what its table says. A setting disables and enables it, an exception hides what it finds at a place, and the report tells what it judged, as with any rule.

### Where it is there

A custom rule is there for the configuration that writes it and for those in the folders below. One that stands elsewhere and names it is refused, as for a rule there is not.

**Note.** A setting for it outside the folder would set nothing, and nobody would be told.

## Interactions

[`rule`](../PLUMB-16/SPEC.md#rule) shows the custom rules of the repository it is run in. `found_in` and `not_found_in` are what it shows as their examples.

A rule of a style that a repository only gives the values, such as the names of what it has given up, is still the style's: its sentence is one that many repositories hold.

## Alternatives considered

- **One rule of the style whose values are regular expressions.** Every sentence would share one name, one severity and one reason, and disabling one would disable all of them.
- **More to match with**, such as the kind of a declaration or an expression over several lines. Each would be a word of a language for writing rules, and the next sentence would need another. A sentence that a line does not tell is written in a [plugin](../PLUMB-20/SPEC.md), in a language that is already there.
- **Requiring a reason and examples.** Where the message and the regular expression say all there is to say, whoever writes the rule would say it again to have it read.

## Notes

**Note.** What a regular expression costs is its writer's. One that can match a line in many ways may try them all, and the cost then grows far faster than the line does.
