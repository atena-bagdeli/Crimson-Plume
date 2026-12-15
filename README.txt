Pixel Knight  (Godot 4.2 or newer)

Run: open Godot -> Import -> select project.godot -> press F5.
IMPORTANT: if keys do nothing, CLICK INSIDE the game window first (Godot 4.4+ embeds the game in the editor).

Controls
  Keyboard : A/D or arrows = move | Space/W/Up/Z = jump | Shift/X = run | J/K/F = sword attack
             E/S/Down = talk to merchants and NPCs | Q = drink Power Potion | Tab/N = world map | M = mute | R = restart
  Mouse/touch : on-screen buttons (bottom of the screen); click shop rows / BUY buttons
  Gamepad  : stick/D-pad = move, A = jump, X/Y = attack, B/RB = run
  Intro, boss lore, map, ending: Space/Enter = next, Esc/Tab/click = skip/close

Combat   : stomp (2 dmg) or swing the sword (Lv1-4 = 1/2/4/7 dmg, +1 with Power Potion). Damage numbers pop up on every hit.
           Spiked slimes can't be stomped. Armored slimes have 4 HP. Gold slimes run away but drop 12 coins.
Shop     : 4 merchants. Sword, Armor, Winged Boots upgrades, Heart Crystal, Flask, Power Potion, Coin Magnet, Armor Polish.
Road     : NPCs, treasure chests, slime rain, bat swarms, crumbling/moving platforms, fire jets, a thunderstorm and a fog bank.
Bosses   : Slime King, Black Knight, Ember the Cursed Drake and THE HOLLOW KING (3 phases). A road map appears after each.
Ending   : reach the Royal Tower after the last boss.

Regenerate assets:  python3 tools/gen_art.py   |   python3 tools/gen_audio.py
