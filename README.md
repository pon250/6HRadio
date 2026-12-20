# 6H Radio

**お湯を入れて3分でラーメン。AIとにらめっこして6時間でネットラジオプレイヤー。**

**A HARD LITTLE RADIO.**  
*AI-assisted. Amateur-built. Personally tuned.*

6H Radio is a small Windows internet-radio player made for personal use with the help of AI coding. It grew from a simple wish: listen to internet radio, see the current track and album artwork, and keep a short history without leaving a browser tab running.

This is not a grand invention. It is a personal arrangement of familiar building blocks, put together into a shape that happens to be useful to its author. The source is shared freely in the hope that someone else will use it as a starting point and make a version that suits them better.

## Features

- Plays internet radio streams.
- Displays track information supplied in ICY stream metadata.
- Looks up album artwork through the Apple iTunes Search API.
- Keeps a short, in-session recent-track list.
- Supports multiple stream URLs, trying the next URL when playback fails.
- Provides play/pause, next-stream and volume controls.
- Uses a lightweight Windows desktop UI rather than a browser-based player.
- Includes an optional JScript launcher for starting the matching PowerShell script without showing a console window.

## Files

- `6HRadio.ps1`: the player.
- `6HRadio.js`: optional Windows Script Host JScript launcher. It looks for a PS1 file with the same base name in the same folder and starts it.
- `streams.txt`: stream title and URL list.

## Requirements

- Windows.
- Windows PowerShell 5.1.
- .NET Framework components available on a standard Windows installation, including Windows Forms, WPF MediaPlayer, and WindowsBase.
- Internet access to the radio stream and to the iTunes Search API for artwork lookup.

PowerShell 7 has not been tested and may not work.

## Getting started

1. Download `6HRadio.ps1`, `6HRadio.js`, and `streams.txt` into the same folder.
2. Edit `streams.txt` and add one or more HTTP/HTTPS radio stream URLs.
3. Double-click `6HRadio.js` to launch without a visible PowerShell console, or run `6HRadio.ps1` directly.

The launcher is optional. It uses Windows Script Host (JScript), finds the PS1 file with the same base name as itself, and starts it. Keep the two files together and keep their base names identical.

## Stream list format

Each non-empty line that does not begin with `#` is treated as a stream URL. The first line may optionally set the window title:

```text
# title: https://example.com/
https://stream.example.com/radio
https://backup.example.com/radio
```

Multiple URLs are treated as connection candidates, not as a guarantee that they all carry the same station or programme. Stations can change their stream providers and endpoints. If a URL stops working or plays a different feed, check the station's official website for its current player links.

The included `streams.txt` contains public player stream URLs for Flashback Alternatives as an example. These endpoints are controlled by the station and may change.

## Notes

- Track display depends on the station providing usable ICY metadata.
- Album artwork lookup is a best-effort search. Results may be missing or imperfect.
- The recent-track list is temporary and is not saved as a history database.
- The player has been developed and tested primarily for the author's own listening setup. Compatibility with every station, stream format, Windows version, or network environment is not guaranteed.
- Streaming audio and artwork lookup use network connections. Artwork lookup is separate from the radio stream.
- Use stream URLs in accordance with the radio station's terms and conditions.

## Make it your own

You do not need to treat this as a finished product. Give the source to your favourite AI coding assistant and ask it to adapt the layout, add features, remove things you do not need, or support your favourite station.

For example:

- "Make the player narrower and move the artwork."
- "Add a station selector."
- "Save the recent-track history to a file."
- "Change the artwork lookup behaviour."
- "Adapt the player for the streams I listen to."

Try it, see what works, and keep iterating. The point is not to admire this particular arrangement of code. The point is to have fun turning an idea into something useful.

## License

This project is dedicated to the public domain under **CC0 1.0 Universal**, to the extent permitted by law. You may copy, modify, distribute, and use it, including commercially, without asking permission or providing attribution.

See [LICENSE](LICENSE) and the [CC0 1.0 legal code](https://creativecommons.org/publicdomain/zero/1.0/legalcode).

Third-party services, stream URLs, trademarks, and any third-party material remain subject to their respective rights and terms.
