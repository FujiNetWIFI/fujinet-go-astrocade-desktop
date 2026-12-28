/*
 * AstroSettingsWindow -- see SettingsWindow.h.
 *
 * Same keys and defaults as the other frontends' Preferences, so a machine
 * configured in one comes up the same in another. The player a gamepad plays
 * applies at once; everything else restarts the machine when the window
 * closes, and a BIOS imported here starts it.
 *
 * Copyright (C) 2026 Thomas Cherryhomes
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

#import "SettingsWindow.h"

#import "help/HelpWindow.h"

#include "bindings.h"

FUJI_SETTINGS_STORE(store, astrosession);
FUJI_SETTINGS_PADS(pads, astrosession);
FUJI_SETTINGS_ROMS(roms, astrosession);

@implementation AstroSettingsWindow {
    astrosession *_session;
    NSPopUpButton *_bios;
}

+ (NSArray<NSString *> *)paneNames
{
    return @[ @"Machine", @"Input", @"FujiNet", @"ROMs" ];
}

- (instancetype)initWithSession:(astrosession *)session
{
    self = [super initWithSession:session store:&store pads:&pads];
    if (!self) return nil;
    _session = session;
    self.holdsBadAddress = YES;
    return self;
}

- (NSButton *)helpButton { return AstroHelpButton(nil); }
- (void)setHelpContext:(NSString *)context { AstroSetHelpContext(self.window, context); }
- (void)resetBindings { bindings_reset_defaults(_session); }

- (void)set:(NSString *)key value:(int)value
{
    [super set:key value:value];
    if ([key isEqual:@"bios"]) _bios.toolTip = _bios.titleOfSelectedItem;
}

/* ---- Machine ------------------------------------------------------------- */

/* The BIOS choices, each one not imported yet saying so in place of its file's name, which ROMs has. */
- (void)refreshBios
{
    if (!self.built) return;
    [_bios removeAllItems];
    for (int i = 0; astrosession_bios_name(i); i++) {
        NSString *title = @(astrosession_bios_name(i));
        if (!astrosession_rom_item_available(_session, i))
            title = [[title componentsSeparatedByString:@" ("].firstObject stringByAppendingString:@" (not imported)"];
        /* through the menu: addItemWithTitle: drops an item of the same title */
        [_bios.menu addItemWithTitle:title action:nil keyEquivalent:@""];
    }
    const int chosen = [self get:@"bios" fallback:ASTROSESSION_BIOS_ASTRO];
    [_bios selectItemAtIndex:chosen >= 0 && chosen < _bios.numberOfItems ? chosen : 0];
    _bios.toolTip = _bios.titleOfSelectedItem;
}

- (void)refreshRoms
{
    [super refreshRoms];
    [self refreshBios];
}

- (NSView *)buildMachinePane
{
    FujiSettingsForm *form = [self form];
    _bios = [self popUp:@[] key:@"bios" fallback:ASTROSESSION_BIOS_ASTRO];
    [form addLabel:@"System ROM" control:_bios];
    [form addLabel:@"RAM Expansion" control:[self popUp:FujiSettingsNames(astrosession_exp_name)
                                                    key:@"exp" fallback:ASTROSESSION_EXP_NONE]];
    [form addNote:@"These restart the machine when this window closes."];
    return form;
}

/* ---- the others ---------------------------------------------------------- */

- (NSView *)buildInputPane
{
    FujiSettingsForm *form = [self form];
    [form addLabel:nil control:[self box:@"Enable gamepads" key:@"enable_gamepad" fallback:1]];
    [form addNote:@"Restarts the machine when this window closes."];
    [form beginGroup];
    [self addPads:@[ @"Automatic", @"Player 1", @"Player 2", @"Player 3", @"Player 4" ]
            label:@"Plays as" into:form];
    [form addNote:@"Applies at once."];
    [form beginGroup];
    [self addControlsInto:form];
    return form;
}

- (NSView *)buildFujiNetPane
{
    FujiSettingsForm *form = [self form];
    [self addExternal:@"127.0.0.1:11500" into:form];
    [form addNote:@"Where the other FujiNet listens: its [BOIP] port."];
    [form beginGroup];
    [form addNote:@"These restart the machine when this window closes."];
    [form beginGroup];
    [self addWebUIInto:form];
    return form;
}

- (NSView *)buildRomsPane
{
    FujiSettingsForm *form = [self form];
    [form addNote:@"The console's BIOS ROM is not part of the app. Import it from a file, a zip or a "
                  @"folder (MAME's astrocde set works); it is recognised by its checksum."];
    [form beginGroup];
    [self addRoms:&roms path:astrosession_roms_path(_session) into:form];
    return form;
}

- (NSView *)buildPane:(NSString *)name
{
    if ([name isEqual:@"Machine"]) return [self buildMachinePane];
    if ([name isEqual:@"Input"]) return [self buildInputPane];
    if ([name isEqual:@"FujiNet"]) return [self buildFujiNetPane];
    return [self buildRomsPane];
}
@end
