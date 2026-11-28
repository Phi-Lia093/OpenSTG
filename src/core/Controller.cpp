#include "core/Controller.hpp"

#include <SDL3/SDL.h>
#include <SDL3/SDL_keyboard.h>

#include "core/Supervisor.hpp"
#include "core/inttypes.hpp"

// A bound key may be -1, meaning the action has no key at all. Reading keys[-1] would be an
// out-of-bounds read for an action the player deliberately unbound, so the range is checked.
#define KEY_PRESSED(scancode, thButton)                                                            \
    (((scancode) >= 0 && keys[scancode]) ? (thButton) : 0)

u16 Controller::GetInput()
{
    u16 buttons = 0;

    const bool *keys = SDL_GetKeyboardState(NULL);

    // The keys the player has bound, one per action, from the configuration file. Nothing else is
    // read: a key that is not bound here does not reach the game, which is the whole point of
    // being able to bind it. The original also accepted Enter for menu selection and Escape for
    // cancelling alongside the bound keys, so a key nobody had chosen could act.
    const KeyMapping &bound = g_KeyMapping;
    buttons |= KEY_PRESSED(bound.up, TH_BUTTON_UP);
    buttons |= KEY_PRESSED(bound.down, TH_BUTTON_DOWN);
    buttons |= KEY_PRESSED(bound.left, TH_BUTTON_LEFT);
    buttons |= KEY_PRESSED(bound.right, TH_BUTTON_RIGHT);
    buttons |= KEY_PRESSED(bound.shoot, TH_BUTTON_SHOOT);
    buttons |= KEY_PRESSED(bound.bomb, TH_BUTTON_BOMB);
    buttons |= KEY_PRESSED(bound.focus, TH_BUTTON_FOCUS);
    buttons |= KEY_PRESSED(bound.menu, TH_BUTTON_MENU);
    buttons |= KEY_PRESSED(bound.skip, TH_BUTTON_SKIP);
    buttons |= KEY_PRESSED(bound.returnToTitle, TH_BUTTON_Q);
    buttons |= KEY_PRESSED(bound.reset, TH_BUTTON_RESET);
    buttons |= KEY_PRESSED(bound.screenshot, TH_BUTTON_SCREENSHOT);

    return buttons;
}

void Controller::ResetKeyboard()
{
    SDL_ResetKeyboard();
}
