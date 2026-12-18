// HAIR SHADES AS ONE ROUNDED MASS (P8 S6; playtest 2026-11-08 item 34: "the player mane is a flat
// cutout"; docs/aaa-review-2026-11-08.md 2.2). A mane is a stack of cards, and each card lit by
// its own normal is a flat tone with a hard edge. Bending every normal toward the direction
// out from the hair's own middle (xyz, mesh space) by `w` makes the cards light as one soft
// shape, the standard anime hair fix, without new models. Set per INSTANCE by PonyPaint on a
// mesh that is only hair; w 0 (every other mesh) leaves the normal alone.
// Declared right after dither.gdshaderinc in every shader that shares a pony's mesh, so the
// instance slots line up.
instance uniform vec4 hair_center = vec4(0.0);
// IN THE SHADE AS A WHOLE (docs/MAP_AUDIT.md round 4: at dusk the white ponies stayed full
// bright while the ground round them lay in a building's or a tree's long shadow). A pony takes
// no cast shadow from the sun's map (cast_shadow 0: it stair-stepped across her own neck), so
// world/character_shade.gd casts one ray toward the sun from her back and eases this between
// 0 (in the sun) and 1 (in the shade); toon.gdshader takes the sun's share of her light with
// it, like the ground's under the same shadow. Declared here, after hair_center, so the slot is
// the same on the toon, outline and eye materials sharing her mesh (slots match by index).
instance uniform float world_shade = 0.0;
