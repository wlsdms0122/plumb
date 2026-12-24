# PLUMB-4: The values of a rule

Status: accepted

## Summary

A rule may leave values open that its sentence turns on, such as a limit or a list of names. A style gives them, or says that only a repository can. Values are given whole or not at all.

## Motivation

A sentence such as "no comment cites a specification of ours" cannot be judged until somebody says what the specifications are called, and no style can know that for a repository it has not seen. A rule that guessed would be wrong in silence, and one that was skipped without a word would look as if it had passed.

## Rules

### What a value is

The values of a rule are its stored properties. None has a default: where a style has a value to give, it gives it in `standard`. None is optional: each is always written, and TOML has no way to write that there is nothing.

A property is of one of these types and is written as TOML writes it. No other type is taken for it.

| property | written as |
|---|---|
| a string, a boolean | a string, a boolean |
| an integer | an integer its type can hold |
| a float | a float, `1.0` and not `1` |
| one of a few named choices | the string that names it |
| a path | a string, a [path](../PLUMB-7/SPEC.md#the-spelling) from the folder the configuration stands in |
| a list | an array |
| named parts | a table with a key for each part |
| a map from strings | a table whose keys are those strings as they are |

A path is handed to the rule from the root of the repository, and one in `standard` is written from there. A string that is not a path is refused, so none leads out of the folder. Whether anything is at the path is not asked.

What a value may be beyond its type, such as a limit that is at least 1, the rule says when it is made from the values, and values it does not accept are refused.

### The key of a value

A value is written in a configuration under a key made from the name of its property, and so is each named part.

```
property = small , { small | capital | digit } ;
key      = word , { "_" , word } ;
word     = small , { small | digit } ;
small    = "a" | … | "z" ;
capital  = "A" | … | "Z" ;
digit    = "0" | … | "9" ;
```

The name is cut into words, each word is put in small letters, and the words are joined with `_`. A word begins at the start of the name, at a capital that follows a small letter or a digit, and at a capital that a small letter follows.

| property | key |
|---|---|
| `limit` | `limit` |
| `allowedNames` | `allowed_names` |
| `maxURLLength` | `max_url_length` |
| `utf8Only` | `utf8_only` |

No two properties of a rule have one key, and no two parts of one value. No property has the key `enabled` or `reason`, since [a setting](../PLUMB-11/SPEC.md#a-setting) says with them whether the rule is enabled and why it is not. A style with a rule that breaks this, or with a name that is no `property`, is [refused](../PLUMB-17/SPEC.md#a-style).

**Note.** The way back is not one: `max_url` is the key of `maxURL` and of `maxUrl`. An implementation makes the key from the property and never the property from the key.

### The standard

`standard` is the rule with values the style chose. A rule has none exactly where its sentence cannot be judged until a repository gives the values. Such a rule judges nothing where no configuration gives them, and [the report](../PLUMB-14/SPEC.md#what-each-rule-judged) counts what it left unjudged.

A rule with no values always has a standard.

### Whole

What a repository gives stands in place of the standard whole. Every value of the rule is written, and none is taken from the standard or from the configuration of a folder above.

**Note.** A value left out and filled in from elsewhere would change where the elsewhere changed, though nothing was written here. The price is that a repository changing one of three values writes three.

## Interactions

Where in a configuration values stand is [PLUMB-11](../PLUMB-11/SPEC.md)'s, and which are in force at a place is [PLUMB-12](../PLUMB-12/SPEC.md)'s.

## Alternatives considered

- **A default on each value.** The style would then speak in two places, the default and the standard.
- **Merging what is given into the standard.** What is in force at a place would be written nowhere.

## Notes

**Note.** The key of a value is written in the configurations of repositories, so renaming the property breaks each of them.
