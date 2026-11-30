# Build 7 texture packet

Prepared before UI implementation. The existing 530 × 570 unified settings window,
announcer tabs and 440-pixel content area remain the visual baseline.

| Control | Existing texture or template | States |
| --- | --- | --- |
| Trigger selector, playback pool and playback order | `UIPanelButtonTemplate` | Normal, hover, pressed. The active trigger uses the disabled-tab treatment. |
| Enabled and rotation inclusion | [Box.tga](../ChoppersDeathCounter/Textures/Box.tga) and [Checked.tga](../ChoppersDeathCounter/Textures/Checked.tga), matching the library favorite checkbox | Empty and checked. Column labels distinguish favorite and rotation inclusion. |
| Library selection and hover | [Fill.tga](../ChoppersDeathCounter/Textures/Fill.tga) | Existing amber selection and lighter hover. Reserve both checkbox columns from the row highlight. |
| Stop Sound, Include All and Exclude All | `UIPanelButtonTemplate` | Normal, hover, pressed. Stop Sound sits beside Preview. |

Reuse the client templates and existing artwork at their current sizes. The packet
adds no binary texture assets. Keep the amber selection and cream label colors.

## Death Announcer → Options

```text
Existing global switches
Playback configuration summary
[                Choose sounds…                 ]
[ Preview ]       [ Stop Sound ]       [ Channel ]
Existing text size, duration and position sliders
```

## Death Announcer → Sound Library

```text
[ Personal ]    [ Party ]    [ Raid ]      [✓] Enabled
[<]                Category and count               [>]
Search [                                              ]
Fav   In rotation    Sound
[ ]       [✓]        Sound row                        ↕
                     Eight visible rows
Result range                Selected sound
[ Preview ]      [ Stop Sound ]       [ Audio source ]
[ Playback pool                ]     [ Playback order ]
[ Include All                  ]     [ Exclude All    ]
```

Clicking a row assigns it to the trigger being edited. Rotation inclusion applies
to all triggers. The checkbox has no effect on search, selection or manual preview.
Include All and Exclude All apply to the complete rotation library.
