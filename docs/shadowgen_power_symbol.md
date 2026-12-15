# Shadow Generator "No Power" Icon — Problem & Fix Plan

## Problem

Shadow generators are `electric-energy-interface` (EEI) entities. When suppressed (inside
a lamp's light radius), we set `entity.active = false` to stop power production. The Factorio
engine responds by displaying a blinking "no power" lightning bolt icon on the entity. This is
misleading — shadow generators are producers, not consumers — and appears on every generator
in a lamp's radius.

### What doesn't work

| Approach | Outcome |
|---|---|
| `render_no_power_icon = false` in prototype | No effect on EEI entities; only suppresses the icon on consumer-type entities |
| `entity.energy_production = 0` each tick | Runtime error — `energy_production` is not writable from `on_nth_tick` handlers |
| `input_flow_limit = "0W"` on energy source | Fixed spurious consumption stats, did not affect the icon |
| `render_no_power_icon = false` inside `energy_source` | Not a valid field in that position |

The icon is tied to the engine's internal handling of `active = false` on EEI entities and is
not suppressable through any known prototype flag.

---

## Planned Fix: Prototype Swap

Instead of toggling `active`, maintain two prototype variants for each shadow generator size
and swap the placed entity between them when light status changes.

### Prototype pairs

| Size | Active prototype | Suppressed prototype |
|---|---|---|
| 7×7 | `shadow-generator` (160 kW) | `shadow-generator-suppressed` (0 kW) |
| 5×5 | `shadow-generator-mini1` (150 kW) | `shadow-generator-mini1-suppressed` (0 kW) |
| 3×3 | `shadow-generator-mini2` (140 kW) | `shadow-generator-mini2-suppressed` (0 kW) |

The suppressed prototypes are identical to the active ones except `energy_production = "0kW"`
is baked in. Both variants are `active = true` at all times, so the engine never triggers the
"no power" icon. Identical sprites and collision boxes make the swap invisible to the player.

The suppressed variants should use `flags = {"hidden"}` on their item (no item exists for
them) and should not be placeable directly by the player — they exist only as a runtime
swap target.

### Swap logic (control.lua)

Replace the current `entity.active = not lit` call in the `on_nth_tick(60)` shadow generator
loop with a `swap_shadow_gen(entity, target_name)` helper that:

1. Checks whether the entity is already the correct prototype (no-op if already correct,
   to avoid unnecessary destroy/create on every tick).
2. Records the entity's `position`, `force`, `quality`, and `direction` before destroying it.
3. Calls `entity.destroy()`.
4. Calls `surface.create_entity({ name = target_name, position, force, quality, direction,
   raise_built = false })` to place the replacement.
5. Updates `storage.shadow_generators` — removes the old `unit_number` entry, inserts the
   new entity under its new `unit_number`.
6. Calls `apply_shadow_gen_quality` on the new entity if swapping to the active variant
   (to restore quality-scaled production; the suppressed variant ignores this since
   production is 0 regardless).
7. Returns the new entity so the caller can continue using it within the same tick.

### Suppressed → Active name map (needed for step 6)

```lua
local SHADOW_GEN_SUPPRESSED = {
  ["shadow-generator"]       = "shadow-generator-suppressed",
  ["shadow-generator-mini1"] = "shadow-generator-mini1-suppressed",
  ["shadow-generator-mini2"] = "shadow-generator-mini2-suppressed",
}
local SHADOW_GEN_ACTIVE = {
  ["shadow-generator-suppressed"]       = "shadow-generator",
  ["shadow-generator-mini1-suppressed"] = "shadow-generator-mini1",
  ["shadow-generator-mini2-suppressed"] = "shadow-generator-mini2",
}
```

`SHADOW_GEN_SET` and `SHADOW_GEN_NAMES` in `control.lua` must be extended to include all
six names so that suppressed variants are registered and tracked correctly.

### Edge cases to handle

- **on_built guard**: `raise_built = false` in the `create_entity` call prevents the swap
  from re-triggering `on_built` and double-registering the new entity.
- **on_removed guard**: The `entity.destroy()` call does NOT raise `on_entity_died` or
  `on_pre_player_mined_item` (those are player/death events). `on_removed` will not fire.
  The storage update must be done manually inside `swap_shadow_gen`.
- **Player mining a suppressed entity**: If a player mines a suppressed generator, the item
  returned should be the base (active) item — e.g., `shadow-generator`, not
  `shadow-generator-suppressed`. Set `minable.result` on the suppressed prototype to the
  active item name.
- **Quality**: Pass `quality = entity.quality` into `create_entity` to preserve quality tier
  across the swap.
- **Marker cleanup**: The unlit marker (orange lamp overlay) is stored by unit_number.
  The old marker must be hidden before destroy and re-shown on the new entity if needed,
  since the unit_number changes.
