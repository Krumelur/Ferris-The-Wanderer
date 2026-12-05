# Ferris on DOS

This archive preserves the original Pascal sources and tools, release documentation, and Deluxe Paint artwork from the 1993 release. The manual credits CHROME (René Ruppert) for the game and level editor.

| File | From the original release |
| --- | --- |
| [FERRIS.PAS](Source/FERRIS.PAS) | The 4,322-line game program, including inline x86 assembly and the v2.00 release date |
| [EDITOR.PAS](Source/EDITOR.PAS) | The DOS level editor |
| [VAS.PAS](Source/VAS.PAS) and [SPRITES.PAS](Source/SPRITES.PAS) | VGA support and compiled-sprite loading and drawing |
| [FILE_ID.DIZ](Source/FILE_ID.DIZ) | The short description that accompanied the game on bulletin boards |
| [FERRIS.DOC](Source/FERRIS.DOC) | The game manual, including credits, playing hints, and hardware troubleshooting |

FERRIS.PAS and FERRIS.DOC were converted from DOS code page 437 to UTF-8. Old contact details were removed from the manual and the game's contact screen. The manual's remarks about tracker modules reflect what was written in 1993. The current soundtrack credits and provenance are in the [third-party notices](../THIRD_PARTY_NOTICES.md).

The DOS sources are provided for reading. A Turbo Pascal build would also need the linked objects, compiler dependencies, and game data. The Godot project runs with the assets included in this repository. [Open the Godot project](../src/project.godot)
