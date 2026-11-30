# NetrekServerLib

The game engine core of a classic [Netrek](https://www.netrek.org/) server, as a Swift package with no networking.
It runs the galaxy at the classic rules: ships, weapons, planets, armies, robots and the empire and bronco game
styles. You bring the transport, through the `PlayerTransport` protocol: a TCP server, or pipes inside an app.

It grew from Darrell Root's [Swift Netrek server](https://github.com/darrellroot/netrek-server-swift), with
classic-rules fixes made for the [Parallax](https://github.com/silentspice/parallax) client, which builds against
it. The packets come from the `NetrekWire` product of [NetrekProtocol](https://github.com/silentspice/NetrekProtocol).

This is a published copy. The work happens in a private repository, and each release is copied here as one commit,
"Sync from Silent Spice, <date>". See [CONTRIBUTING.md](CONTRIBUTING.md).

## Using it

```swift
dependencies: [
    .package(url: "https://github.com/silentspice/NetrekServerLib.git", branch: "main"),
],
targets: [
    .target(name: "MyServer", dependencies: ["NetrekServerLib"]),
]
```

Set `serverConfiguration` before you make a `Universe`, give each connection a `PlayerTransport`, and feed what it
receives to the client packet dispatcher. A game that is not the classic multiplayer game, such as a training
mission, plugs in through `GameDirector` (`Sources/NetrekServerLib/GameDirector.swift`).

## Building and testing

macOS 12, iOS 15 and tvOS 15 or later, with Swift 5.9 or later.

```bash
swift build
swift test
```

On a Mac with more than one Swift toolchain, use `xcrun swift test`.

## What is not here

The training missions, their robots (`RobotModel2`) and their tests are part of the Parallax App Store app and are
kept in a private package. We plan to publish them around three years after Parallax 1.0, so about December 2029,
under the MIT License. This is our plan, not a binding commitment.

## Licence

MIT. See [LICENSE](LICENSE). Every file that began in Darrell Root's server keeps its "Created by Darrell Root"
header. Some rules follow the classic Netrek server, whose copyright notices are in [NOTICE.md](NOTICE.md). Its dependencies: swift-log and swift-crypto (Apache License 2.0) and NetrekProtocol (MIT).

## Thanks

To Darrell Root, who wrote the Swift Netrek server this grew from and released it under the MIT License, and to
everyone who has written, run or played Netrek since 1989.
