# R6: the menu shows the real setting

2026-12-12. App commit `1dd277c31524a43b9cae13e355b413d5ca0ece93`, installed as `/Applications/Frog.app`, running since the restart (process 650, started 22:25:41). Result: **passed**.

The owner removed Frog under Login Items in System Settings, opened Frog's menu, and reported that the checkmark was gone.

macOS's log agrees, and shows that the test was done twice:

| Time | What macOS recorded |
|---|---|
| 22:42:50 | Frog's login item removed (`removeItemWithUUID`), with the Login Items page of System Settings open |
| 22:42:54 | Frog asked for the setting, as it does when its menu opens. Answer: not registered. |
| 22:42:56 | Turned on from Frog's menu |
| 22:42:59 | Removed again, with the same request |
| 22:43:00 | Frog asked again. Answer: not registered. |

Frog was never restarted in between. So it asked macOS each time and didn't rely on what it knew before, which is what this check is for.

The setting was **off** when this was written.
