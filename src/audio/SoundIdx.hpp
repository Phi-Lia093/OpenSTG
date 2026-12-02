#pragma once

// The sound a game event plays, by the number `assets/audio/se.toml` describes.
//
// The numbers are the original's, and they are not contiguous: several effects share a sample with
// different volumes, which is why the table has more entries than there are files.
enum SoundIdx
{
    SOUND_SHOOTING = 0,
    SOUND_PICHUN = 4,
    SOUND_BOMB_SAKUYA_A = 5,
    SOUND_BOMB_REIMARI = 6,
    SOUND_BOMB_MARISA_A_FOCUS = 7,
    SOUND_SELECT = 10,
    SOUND_BACK = 11,
    SOUND_MOVE_MENU = 12,
    SOUND_BOMB_REIMU_A = 13,
    SOUND_BOMB = 14,
    SOUND_ENEMY_SPELLCARD_END = 15,
    SOUND_BOMB_SAKUMARI = 19,
    SOUND_ENEMY_DAMAGED = 20,
    SOUND_ITEM_GET = 21,
    SOUND_DIR_CHANGING = 25,
    SOUND_EXTEND = 28,
    SOUND_LOW_SPELL_TIME_WARNING = 29,
    SOUND_GRAZE = 30,
    SOUND_POWERUP = 31,
    SOUND_BORDER_ACTIVATE = 32,
    SOUND_BORDER_BREAK = 33,
    SOUND_BORDER_ACTIVATE2 = 36,
    SOUND_PAUSED = 37
};
