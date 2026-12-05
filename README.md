# Ferris the Wanderer

AI Port of 256-color DOS platformer I made in 1993 as "MEGAHACK". Brought back to life in Godot in 2026 using OpenAI Codex.

**27 levels, three bosses, and your old-fashioned level passwords.**

![The Ferris title screen, with the original wooden menu and a new keyboard guide](screenshots/title.png)

[Play in Godot](#play) · [Read the original Turbo Pascal source](original_game_assets/Source/FERRIS.PAS) · [The VGA graphics routines](#when-a-sprite-was-a-program) · [How the AI port was made](#how-the-ai-port-was-made)

## Before the internet

I started writing Ferris around 1992 or ’93. The source gives the v2.00 release an exact date, **17 December 1993** - by that time I had just turned 17. I wrote the game in Turbo Pascal 7 with bits of x86 assembler and created the graphics myself in **Deluxe Paint 2e**. Ferris ran at 320×200 in 256 colors, with Amiga tracker modules playing through a Sound Blaster and sound effects on AdLib. [Original release date](original_game_assets/Source/FERRIS.PAS#L2825-L2831)

I had no AI. And internet...heck no! I tried things, ran the game, and tried again. There were hours-long phone calls with friends who were every bit as nerdy as I was. The release notes still sound like us. The BBS blurb promised "Absolutely smooth scrolling combined with true 256 colored graphics” and the manual suggested fixing a stubborn Return key by trying to "hack around wildly" on the keyboard. [BBS description](original_game_assets/Source/FILE_ID.DIZ) · [DOS manual](original_game_assets/Source/FERRIS.DOC)

This year, I celebrated my 50th birthday. It’s been more than 30 years since I started, and I still remember how excited I was to make this thing move. I remember the main program as a 5,000-line plate of spaghetti code. The file is actually 4,322 lines, with more Pascal and assembly in the surrounding units. This is a little piece of my life I wanted to leave somewhere people could still play it and see how it was made. [Original game source](original_game_assets/Source/FERRIS.PAS) · [DOS source archive](original_game_assets)

| Jumping through the early levels | The Bee fight in level 9 |
| --- | --- |
| ![Ferris jumping across a grassy level with ladders, mushrooms, and bees](screenshots/level-02.png) | ![Ferris in the water below the giant Bee boss](screenshots/bee-boss.png) |

## Play

This remake is an experiment and a demo of what AI can do with an old codebase. Playtesting has been limited. The game is also really difficult. I don’t know what I was thinking back then. :-) The original level editor and extra utilities remain DOS-only.

Open [src/project.godot](src/project.godot) in **Godot 4.7** and run the project. Use **Up/Down** and **Enter** to choose **Start Game**, then press **Enter** on the empty password prompt. The converted art, levels, sound effects, and replacement music are bundled.

| Action | Default controls |
| --- | --- |
| Move or climb | Arrow keys, WASD, D-pad, or left stick |
| Jump | Ctrl, Space, or the gamepad bottom face button |
| Shoot | Alt, X, or the gamepad left face button |
| Leave the helicopter | Down + Jump |
| Pause | P or gamepad Start |
| Retry at the cost of a life | Esc during play |
| Return to title | Shift+X |
| Toggle sound effects or music | Shift+S or Shift+M |
| Toggle fullscreen | F11 |

The resizable window scales the 320×200 game by whole numbers to keep the pixels sharp. Change bindings under **Project → Project Settings → Input Map**. Open any of the [27 level scenes](src/scenes/levels) and press **F6 in the editor** to play that level directly.

## When a sprite was a program

My friend **Roland Ellermeyer** came up with and implemented our compiled-sprite routines. I drew the images in Deluxe Paint 2e. Roland’s converter read each image pixel by pixel and generated x86 machine code for the frame. Load that frame, pass in X and Y, and call it. The sprite appeared on screen. The work of deciding which pixels to copy and which to skip had already been done when we built the sprite.

[VAS.PAS](original_game_assets/Source/VAS.PAS#L128-L139) contains the VGA support layer. In the game, the DOS sprite loader’s [`PutSprite` entry point](original_game_assets/Source/SPRITES.PAS#L83-L100) looks up the row offset for Y, uses X to calculate the byte offset and initial VGA plane mask, then calls the code loaded for the frame. This is the actual call for drawing Ferris during play. [Game loop](original_game_assets/Source/FERRIS.PAS#L4055-L4058)

```pascal
PutSprite(Player.Segm[Player.ActAnim+Player.AnimIndex], Player.X, Player.Y+YPos);
```

Here’s a simplified fragment of the kind of code a frame could contain. The source pointer is already at the frame’s palette bytes and the destination is on one of VGA’s four interleaved planes.

```asm
movsb        ; Copy one palette index, say red, to VGA memory
add di, 3    ; Skip three transparent positions without writing
mov cx, 2
rep movsd    ; Two 386 doubleword copies, eight pixel bytes on this plane
```

The transparent spots were just gaps in the writes. Wherever the converter found a run of opaque pixels in a plane, it could copy four bytes at a time with the 386’s 32-bit instruction and repeat that for longer runs. Seeing how many sprites we could draw that way felt miraculous. When I came back to the game, Codex recognized those same instructions in the sprite files and recovered the pixels for Godot’s texture atlases. [Sprite decoder](src/tools/import_original.py#L66-L113)

## How the AI port was made

I pointed **OpenAI Codex (GPT-6)** at the old project. A playable Godot port started taking shape in minutes. The part that still gets me is that the agent decoded file formats I’d written myself and no longer remembered. I set the rules for the port, played the results, and asked for changes where they mattered, including keeping the original feel and making the levels practical to work on in Godot.

- **Recover the data.** Python tools read the VGA palettes, PCX screens, and level records. The sprite files turned out to contain small x86 drawing routines. The importer interprets their pixel-copy and VGA plane operations offline and writes ordinary PNG atlases. [Asset importer](src/tools/import_original.py)
- **Carry over the gameplay.** Codex translated the Pascal movement, collisions, enemy routines, and boss logic into GDScript. The simulation runs at a fixed 70 Hz, preserving the original integer-pixel rules across render frame rates. [Player movement](src/gameplay/ferris_player.gd) · [Stage simulation](src/gameplay/ferris_stage.gd)
- **Make it usable in Godot.** The 27 levels are editable `TileMapLayer` scenes with reusable player, enemy, and boss scenes. Godot handles the window, rendering, input, and audio. The effects are WAV approximations from the original AdLib patches. [Level scenes](src/scenes/levels) · [Enemy scenes](src/scenes/enemies) · [Boss scenes](src/scenes/bosses)

My favorite part of the project is that I can trace the same idea from something I wrote as a teenager to code I can run today. If you want to see what the conversion actually changed, start with [`MoveWorms` in Pascal](original_game_assets/Source/FERRIS.PAS#L1947) and [`_advance_worm()` in GDScript](src/gameplay/ferris_enemy.gd).

## Music and licenses

The new soundtrack is **Platformer Music** by **Mopz**, released under **CC0 1.0**. The original tracker modules and their WAV renders stay out of the public repository. If you already have local renders, put them in Godot’s `user://music/` folder and press **F6 while the game is running** to switch. The [optional renderer](src/tools/render_soundtrack.py) takes an explicit path to your copy of the DOS game data. [Mopz on OpenGameArt](https://opengameart.org/content/platformer-music) · [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)

As with Cosmo Blue, my code is available under the **MIT License**, and original creative assets by René Ruppert are available under **CC BY 4.0**. The complete campaign is shared under CC BY 4.0 with permission. You’re welcome to study, adapt, and share what those licenses cover. I’d love a credit and a note if you make something with it. [Cosmo Blue Open Source](https://github.com/Krumelur/CosmoBlue-Godot-OSS) · [MIT License](LICENSE) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)

The [DOS archive](original_game_assets) contains the original Pascal sources and tools, Deluxe Paint artwork, and release documents. The [third-party notices](THIRD_PARTY_NOTICES.md) preserve the MEGAHACK credits and identify which music ships with the port.
