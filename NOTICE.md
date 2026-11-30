# Notices

NetrekServerLib is under the MIT License in `LICENSE`. It grew from Darrell Root's Swift Netrek server
(https://github.com/darrellroot/netrek-server-swift, MIT License, Copyright (c) 2020 Darrell Root); the files that
began there keep their "Created by Darrell Root" headers.

## The classic Netrek server

Parts of the engine follow the rules, timings and values of the classic Netrek server, the "Vanilla" server
maintained by James Cameron (https://github.com/quozl/netrek-server, read at commit 436661a): among them the
weapon and planet timings in `Model/Universe.swift`, `Model/Player.swift`, `Model/Torpedo.swift` and
`Model/Plasma.swift`, the ship values in `Enumerations/ShipType.swift` and the death codes in
`Enumerations/WhyDead.swift`. They are written in Swift for this package, not copied, but as a precaution its
copyright notices are carried here, as they ask to appear in all copies. They are permissive notices, not copyleft.

`include/copyright.h`:

```
/*
	Copyright (c) 1986 	Chris Guthrie

Permission to use, copy, modify, and distribute this
software and its documentation for any purpose and without
fee is hereby granted, provided that the above copyright
notice appear in all copies and that both that copyright
notice and this permission notice appear in supporting
documentation.  No representations are made about the
suitability of this software for any purpose.  It is
provided "as is" without express or implied warranty.

	Copyright 1989		Kevin P. Smith
				Scott Silvey

ditto.
        Copyright (c) 1993      Tedd Hadley
                                Heiko Wengler
        (Short packets code, formerly marked with a #define SHORT_PACKETS)

ditto.
*/

```

`include/copyright2.h`:

```
/*
	Copyright 1989		Kevin P. Smith
				Scott Silvey

Permission to use, copy, modify, and distribute this
software and its documentation for any purpose and without
fee is hereby granted, provided that the above copyright
notice appear in all copies.
*/

```

## Packages

- NetrekProtocol (https://github.com/silentspice/NetrekProtocol), MIT License, for the packet structs.
- swift-log (https://github.com/apple/swift-log) and swift-crypto (https://github.com/apple/swift-crypto), Apache
  License 2.0.
