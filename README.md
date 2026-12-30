# threefry

Use this package when you need random bits that are the same for the same seed on every machine, and that you can ask for in any order: the value for a seed, a stream and an index, with no earlier value computed first.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/threefry", branch: "main")`
- `.product(name: "Threefry", package: "threefry")`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Threefry` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Threefry

- `Threefry` (enum)
- `Threefry.Block` (struct)
- `Threefry.Draws` (struct)
- `Threefry.Generator` (struct)
- `Threefry.Jitter` (struct)
- `Threefry.Jitter.Iterator` (struct)
- `Threefry.Jitter.Spread` (struct)
- `Threefry.Jitter.Spread.Error` (enum)
- `Threefry.Key` (struct)
